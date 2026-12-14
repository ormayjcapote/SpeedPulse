import Foundation
import Network
import Security

private final class AtomicFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Bool

    init(_ initialValue: Bool) {
        self.value = initialValue
    }

    func get() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func set(_ newValue: Bool) {
        lock.lock()
        value = newValue
        lock.unlock()
    }
}

private final class SessionHolder: @unchecked Sendable {
    private let lock = NSLock()
    private var session: URLSession?

    func set(_ newSession: URLSession?) {
        lock.lock()
        session = newSession
        lock.unlock()
    }

    func cancelAndClear() {
        lock.lock()
        let current = session
        session = nil
        lock.unlock()
        current?.invalidateAndCancel()
    }
}

private final class TransferByteCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var totalBytes: Int64 = 0

    func add(_ bytes: Int64) {
        lock.lock()
        totalBytes += bytes
        lock.unlock()
    }

    func read() -> Int64 {
        lock.lock()
        let value = totalBytes
        lock.unlock()
        return value
    }

    func reset() {
        lock.lock()
        totalBytes = 0
        lock.unlock()
    }
}

private final class DownloadStreamDelegate: NSObject, URLSessionDataDelegate {
    let counter: TransferByteCounter
    let onTaskCompleted: (URLSession, Int) -> Void

    init(counter: TransferByteCounter, onTaskCompleted: @escaping (URLSession, Int) -> Void) {
        self.counter = counter
        self.onTaskCompleted = onTaskCompleted
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        counter.add(Int64(data.count))
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let nsError = error as NSError?, nsError.code == NSURLErrorCancelled {
            return
        }
        onTaskCompleted(session, task.taskIdentifier)
    }
}

private final class UploadStreamDelegate: NSObject, URLSessionTaskDelegate {
    let counter: TransferByteCounter
    let onTaskCompleted: (URLSession, Int) -> Void

    init(counter: TransferByteCounter, onTaskCompleted: @escaping (URLSession, Int) -> Void) {
        self.counter = counter
        self.onTaskCompleted = onTaskCompleted
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didSendBodyData bytesSent: Int64,
        totalBytesSent: Int64,
        totalBytesExpectedToSend: Int64
    ) {
        counter.add(bytesSent)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let nsError = error as NSError?, nsError.code == NSURLErrorCancelled {
            return
        }
        onTaskCompleted(session, task.taskIdentifier)
    }
}

@MainActor
final class SpeedTestEngine: ObservableObject {
    @Published var phase: TestPhase = .idle
    @Published var currentSpeedMbps: Double = 0.0
    @Published var phaseProgress: Double = 0.0

    @Published var pingMs: Double = 0.0
    @Published var minPingMs: Double = 0.0
    @Published var jitterMs: Double = 0.0

    @Published var downloadMbps: Double = 0.0
    @Published var downloadPeakMbps: Double = 0.0

    @Published var uploadMbps: Double = 0.0
    @Published var uploadPeakMbps: Double = 0.0

    @Published var downloadSamples: [SpeedSample] = []
    @Published var uploadSamples: [SpeedSample] = []

    @Published var metadata: NetworkMetadata = .empty
    @Published var isLoadingMetadata: Bool = false
    @Published var interfaceType: NetworkInterfaceType = .other
    @Published var lastCompletedResult: SpeedTestResult?

    private let pathMonitor = NWPathMonitor()
    private let monitorQueue = DispatchQueue(label: "com.speedpulse.networkmonitor")
    private var activeTask: Task<Void, Never>?
    private let sessionHolder = SessionHolder()

    // Cloudflare Speed Test public endpoints (free, high-capacity global Anycast CDN)
    private let cloudflareMetaURL = URL(string: "https://speed.cloudflare.com/meta")!
    private let cloudflarePingBase = "https://speed.cloudflare.com/__down?bytes=0"
    private let cloudflareDownBase = "https://speed.cloudflare.com/__down?bytes=25000000"
    private let cloudflareUpURL = URL(string: "https://speed.cloudflare.com/__up")!

    // Fallback download URLs if Cloudflare is unavailable
    private let fallbackDownloadURLs: [URL] = [
        URL(string: "https://proof.ovh.net/files/10Mb.dat")!,
        URL(string: "https://ash-speed.hetzner.com/100MB.bin")!
    ]

    // Pre-generated random upload payload (4 MB) so proxies cannot compress zeros
    private lazy var uploadPayload: Data = {
        let size = 4 * 1024 * 1024
        var bytes = [UInt8](repeating: 0, count: size)
        let status = SecRandomCopyBytes(kSecRandomDefault, size, &bytes)
        if status != errSecSuccess {
            for i in 0..<size {
                bytes[i] = UInt8(truncatingIfNeeded: (i &* 31) ^ (i >> 3))
            }
        }
        return Data(bytes)
    }()

    init() {
        startNetworkMonitoring()
        Task {
            await fetchNetworkMetadata()
        }
    }

    deinit {
        pathMonitor.cancel()
        sessionHolder.cancelAndClear()
    }

    private func startNetworkMonitoring() {
        pathMonitor.pathUpdateHandler = { [weak self] path in
            let detected: NetworkInterfaceType
            if path.status != .satisfied {
                detected = .offline
            } else if path.usesInterfaceType(.wiredEthernet) {
                detected = .ethernet
            } else if path.usesInterfaceType(.wifi) {
                detected = .wifi
            } else if path.usesInterfaceType(.cellular) {
                detected = .cellular
            } else {
                detected = .other
            }

            Task { @MainActor [weak self] in
                guard let self = self else { return }
                let previous = self.interfaceType
                self.interfaceType = detected
                if previous == .offline && detected != .offline {
                    await self.fetchNetworkMetadata()
                }
            }
        }
        pathMonitor.start(queue: monitorQueue)
    }

    private func setActiveTransferSession(_ session: URLSession?) {
        sessionHolder.set(session)
    }

    private func cancelTransferSession() {
        sessionHolder.cancelAndClear()
    }

    func startTest(strings: AppStrings, onComplete: @escaping (SpeedTestResult) -> Void) {
        if phase.isRunning {
            stopTest()
            return
        }

        if interfaceType == .offline {
            phase = .failed(strings.errorOffline)
            return
        }

        resetMetrics()
        phase = .connecting
        phaseProgress = 0.03

        activeTask = Task { [weak self] in
            guard let self = self else { return }
            await self.executeFullTest(strings: strings, onComplete: onComplete)
        }
    }

    func stopTest() {
        activeTask?.cancel()
        activeTask = nil
        cancelTransferSession()
        if phase.isRunning {
            phase = .cancelled
            currentSpeedMbps = 0.0
            phaseProgress = 0.0
        }
    }

    private func resetMetrics() {
        currentSpeedMbps = 0.0
        phaseProgress = 0.0
        pingMs = 0.0
        minPingMs = 0.0
        jitterMs = 0.0
        downloadMbps = 0.0
        downloadPeakMbps = 0.0
        uploadMbps = 0.0
        uploadPeakMbps = 0.0
        downloadSamples = []
        uploadSamples = []
    }

    func fetchNetworkMetadata() async {
        guard interfaceType != .offline else { return }
        isLoadingMetadata = true
        defer { isLoadingMetadata = false }

        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 6
        config.timeoutIntervalForResource = 8
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }

        // Primary: Cloudflare speed meta endpoint
        do {
            var request = URLRequest(url: cloudflareMetaURL)
            request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            request.setValue("SpeedPulse/1.0 (macOS)", forHTTPHeaderField: "User-Agent")

            let (data, response) = try await session.data(for: request)
            if let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
               let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                let ip = (json["clientIp"] as? String) ?? ""
                let isp = (json["asOrganization"] as? String) ?? ""
                let city = (json["city"] as? String) ?? ""
                let country = (json["country"] as? String) ?? ""
                let colo = (json["colo"] as? String) ?? ""

                var serverDisplay = "Cloudflare Edge"
                if !colo.isEmpty {
                    serverDisplay = !city.isEmpty
                        ? "Cloudflare • \(city) (\(colo))"
                        : "Cloudflare Edge (\(colo))"
                }

                self.metadata = NetworkMetadata(
                    ipAddress: ip,
                    isp: isp.isEmpty ? "Internet Provider" : isp,
                    city: city,
                    country: country,
                    serverLocation: serverDisplay
                )
                return
            }
        } catch {
            // Fall through to backup metadata endpoint
        }

        // Fallback: ipwho.is
        if let fallbackURL = URL(string: "https://ipwho.is/") {
            do {
                let (data, response) = try await session.data(from: fallbackURL)
                if let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                   let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    let ip = (json["ip"] as? String) ?? ""
                    let city = (json["city"] as? String) ?? ""
                    let country = (json["country"] as? String) ?? ""
                    let conn = json["connection"] as? [String: Any]
                    let isp = (conn?["isp"] as? String) ?? (conn?["org"] as? String) ?? ""

                    let location = [city, country].filter { !$0.isEmpty }.joined(separator: ", ")
                    self.metadata = NetworkMetadata(
                        ipAddress: ip,
                        isp: isp.isEmpty ? "Internet Provider" : isp,
                        city: city,
                        country: country,
                        serverLocation: location.isEmpty ? "Global Edge Server" : location
                    )
                }
            } catch {
                // Keep existing metadata if available
            }
        }
    }

    private func executeFullTest(strings: AppStrings, onComplete: @escaping (SpeedTestResult) -> Void) async {
        // Phase 1: Metadata & warm connection
        if metadata.ipAddress.isEmpty {
            await fetchNetworkMetadata()
        }
        if Task.isCancelled { return }

        // Phase 2: Ping & Jitter
        phase = .ping
        phaseProgress = 0.08
        let pingSuccess = await measurePingAndJitter()
        if Task.isCancelled { return }
        if !pingSuccess {
            phase = .failed(strings.errorNetwork)
            currentSpeedMbps = 0
            return
        }

        // Phase 3: Download Speed
        phase = .download
        let downloadSuccess = await measureDownloadSpeed()
        if Task.isCancelled { return }
        if !downloadSuccess {
            phase = .failed(strings.errorNetwork)
            currentSpeedMbps = 0
            return
        }

        // Brief pause before upload phase so visual transition feels smooth
        currentSpeedMbps = 0
        try? await Task.sleep(nanoseconds: 250_000_000)
        if Task.isCancelled { return }

        // Phase 4: Upload Speed
        phase = .upload
        _ = await measureUploadSpeed()
        if Task.isCancelled { return }

        // Complete
        phaseProgress = 1.0
        currentSpeedMbps = downloadMbps
        phase = .completed

        let result = SpeedTestResult(
            downloadMbps: downloadMbps,
            downloadPeakMbps: max(downloadPeakMbps, downloadMbps),
            uploadMbps: uploadMbps,
            uploadPeakMbps: max(uploadPeakMbps, uploadMbps),
            pingMs: pingMs,
            minPingMs: minPingMs,
            jitterMs: jitterMs,
            isp: metadata.isp.isEmpty ? strings.unavailableValue : metadata.isp,
            serverLocation: metadata.serverLocation.isEmpty ? "Cloudflare Edge" : metadata.serverLocation,
            ipAddress: metadata.ipAddress,
            interfaceType: interfaceType
        )
        lastCompletedResult = result
        onComplete(result)
    }

    private func measurePingAndJitter() async -> Bool {
        let config = URLSessionConfiguration.ephemeral
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.urlCache = nil
        config.timeoutIntervalForRequest = 6
        config.httpMaximumConnectionsPerHost = 1
        let session = URLSession(configuration: config)
        setActiveTransferSession(session)
        defer {
            session.invalidateAndCancel()
            setActiveTransferSession(nil)
        }

        // Warm-up request (DNS + TLS)
        if let warmURL = URL(string: "\(cloudflarePingBase)&warmup=\(UUID().uuidString)") {
            var warmReq = URLRequest(url: warmURL)
            warmReq.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            _ = try? await session.data(for: warmReq)
        }

        if Task.isCancelled { return false }

        let totalSamples = 10
        var rtts: [Double] = []

        for index in 0..<totalSamples {
            if Task.isCancelled { return false }

            guard let url = URL(string: "\(cloudflarePingBase)&s=\(index)&t=\(UUID().uuidString)") else { continue }
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData

            let start = DispatchTime.now().uptimeNanoseconds
            do {
                let (_, response) = try await session.data(for: request)
                let end = DispatchTime.now().uptimeNanoseconds
                if let http = response as? HTTPURLResponse, (200...399).contains(http.statusCode) {
                    let ms = Double(end - start) / 1_000_000.0
                    rtts.append(ms)

                    let sorted = rtts.sorted()
                    let minVal = sorted.first ?? ms
                    let trimCount = max(1, Int(Double(sorted.count) * 0.8))
                    let trimmedMean = sorted.prefix(trimCount).reduce(0, +) / Double(trimCount)

                    var jitterVal = 0.0
                    if rtts.count >= 2 {
                        var diffs = 0.0
                        for i in 1..<rtts.count {
                            diffs += abs(rtts[i] - rtts[i - 1])
                        }
                        jitterVal = diffs / Double(rtts.count - 1)
                    }

                    self.minPingMs = minVal
                    self.pingMs = trimmedMean
                    self.jitterMs = jitterVal
                    self.phaseProgress = 0.08 + (Double(index + 1) / Double(totalSamples)) * 0.12
                }
            } catch {
                // Ignore single dropped ping sample unless all fail
            }

            try? await Task.sleep(nanoseconds: 60_000_000)
        }

        return !rtts.isEmpty
    }

    private func measureDownloadSpeed() async -> Bool {
        let primarySuccess = await runDownloadWindow(
            urlProvider: { [cloudflareDownBase] in
                URL(string: "\(cloudflareDownBase)&r=\(UUID().uuidString)")!
            },
            streams: 4,
            durationSeconds: 8.5
        )
        if primarySuccess || Task.isCancelled {
            return primarySuccess
        }

        // Fallback if Cloudflare download endpoint failed
        for fallbackURL in fallbackDownloadURLs {
            if Task.isCancelled { return false }
            let ok = await runDownloadWindow(
                urlProvider: { fallbackURL },
                streams: 3,
                durationSeconds: 7.5
            )
            if ok { return true }
        }
        return false
    }

    private func runDownloadWindow(
        urlProvider: @escaping () -> URL,
        streams: Int,
        durationSeconds: TimeInterval
    ) async -> Bool {
        let counter = TransferByteCounter()
        let shouldContinue = AtomicFlag(true)

        let config = URLSessionConfiguration.ephemeral
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.urlCache = nil
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 25
        config.httpMaximumConnectionsPerHost = streams + 2

        let delegate = DownloadStreamDelegate(counter: counter) { session, _ in
            guard shouldContinue.get() else { return }

            var req = URLRequest(url: urlProvider())
            req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            session.dataTask(with: req).resume()
        }

        let delegateQueue = OperationQueue()
        delegateQueue.maxConcurrentOperationCount = streams + 2
        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: delegateQueue)
        setActiveTransferSession(session)

        defer {
            shouldContinue.set(false)
            session.invalidateAndCancel()
            setActiveTransferSession(nil)
        }

        // Launch parallel download streams
        for _ in 0..<streams {
            var req = URLRequest(url: urlProvider())
            req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            session.dataTask(with: req).resume()
        }

        let startTime = Date()
        let rampUpSeconds: TimeInterval = 1.2
        let windowSeconds: TimeInterval = 1.2
        var history: [(time: TimeInterval, bytes: Int64)] = [(0, 0)]
        var rampBaselineBytes: Int64?
        var rampBaselineTime: TimeInterval?
        var smoothedMbps: Double = 0.0

        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 120_000_000)
            if Task.isCancelled { return false }

            let elapsed = Date().timeIntervalSince(startTime)
            let bytes = counter.read()
            history.append((elapsed, bytes))

            if rampBaselineBytes == nil && elapsed >= rampUpSeconds {
                rampBaselineBytes = bytes
                rampBaselineTime = elapsed
            }

            // Compute sliding window speed for smooth live needle
            let cutoff = max(0, elapsed - windowSeconds)
            if let anchor = history.first(where: { $0.time >= cutoff }) ?? history.first {
                let dt = elapsed - anchor.time
                if dt > 0.08 {
                    let db = max(0, bytes - anchor.bytes)
                    let instantMbps = (Double(db) * 8.0) / (dt * 1_000_000.0)
                    smoothedMbps = smoothedMbps == 0
                        ? instantMbps
                        : (smoothedMbps * 0.65 + instantMbps * 0.35)

                    self.currentSpeedMbps = smoothedMbps
                    self.downloadMbps = smoothedMbps
                    if smoothedMbps > self.downloadPeakMbps {
                        self.downloadPeakMbps = smoothedMbps
                    }
                    self.downloadSamples.append(
                        SpeedSample(timestamp: elapsed, mbps: smoothedMbps, isUpload: false)
                    )
                }
            }

            let progress = min(1.0, elapsed / durationSeconds)
            self.phaseProgress = 0.20 + progress * 0.40

            if elapsed >= durationSeconds {
                break
            }
        }

        shouldContinue.set(false)

        let finalBytes = counter.read()
        let totalElapsed = Date().timeIntervalSince(startTime)
        guard finalBytes > 0, totalElapsed > 0.2 else { return false }

        // Steady-state throughput calculation (excluding initial TCP slow start)
        if let baseBytes = rampBaselineBytes, let baseTime = rampBaselineTime,
           totalElapsed - baseTime > 1.0, finalBytes > baseBytes {
            let steadyMbps = (Double(finalBytes - baseBytes) * 8.0) / ((totalElapsed - baseTime) * 1_000_000.0)
            self.downloadMbps = steadyMbps
            self.downloadPeakMbps = max(self.downloadPeakMbps, steadyMbps)
        } else {
            let avgMbps = (Double(finalBytes) * 8.0) / (totalElapsed * 1_000_000.0)
            self.downloadMbps = avgMbps
            self.downloadPeakMbps = max(self.downloadPeakMbps, avgMbps)
        }

        return true
    }

    private func measureUploadSpeed() async -> Bool {
        let counter = TransferByteCounter()
        let shouldContinue = AtomicFlag(true)
        let streams = 3
        let durationSeconds: TimeInterval = 8.0
        let payload = self.uploadPayload
        let endpoint = self.cloudflareUpURL

        let config = URLSessionConfiguration.ephemeral
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.urlCache = nil
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 25
        config.httpMaximumConnectionsPerHost = streams + 2

        let delegate = UploadStreamDelegate(counter: counter) { session, _ in
            guard shouldContinue.get() else { return }

            var req = URLRequest(url: endpoint)
            req.httpMethod = "POST"
            req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            req.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
            session.uploadTask(with: req, from: payload).resume()
        }

        let delegateQueue = OperationQueue()
        delegateQueue.maxConcurrentOperationCount = streams + 2
        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: delegateQueue)
        setActiveTransferSession(session)

        defer {
            shouldContinue.set(false)
            session.invalidateAndCancel()
            setActiveTransferSession(nil)
        }

        for _ in 0..<streams {
            var req = URLRequest(url: endpoint)
            req.httpMethod = "POST"
            req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            req.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
            session.uploadTask(with: req, from: payload).resume()
        }

        let startTime = Date()
        let rampUpSeconds: TimeInterval = 1.2
        let windowSeconds: TimeInterval = 1.2
        var history: [(time: TimeInterval, bytes: Int64)] = [(0, 0)]
        var rampBaselineBytes: Int64?
        var rampBaselineTime: TimeInterval?
        var smoothedMbps: Double = 0.0

        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 120_000_000)
            if Task.isCancelled { return false }

            let elapsed = Date().timeIntervalSince(startTime)
            let bytes = counter.read()
            history.append((elapsed, bytes))

            if rampBaselineBytes == nil && elapsed >= rampUpSeconds {
                rampBaselineBytes = bytes
                rampBaselineTime = elapsed
            }

            let cutoff = max(0, elapsed - windowSeconds)
            if let anchor = history.first(where: { $0.time >= cutoff }) ?? history.first {
                let dt = elapsed - anchor.time
                if dt > 0.08 {
                    let db = max(0, bytes - anchor.bytes)
                    let instantMbps = (Double(db) * 8.0) / (dt * 1_000_000.0)
                    smoothedMbps = smoothedMbps == 0
                        ? instantMbps
                        : (smoothedMbps * 0.65 + instantMbps * 0.35)

                    self.currentSpeedMbps = smoothedMbps
                    self.uploadMbps = smoothedMbps
                    if smoothedMbps > self.uploadPeakMbps {
                        self.uploadPeakMbps = smoothedMbps
                    }
                    self.uploadSamples.append(
                        SpeedSample(timestamp: elapsed, mbps: smoothedMbps, isUpload: true)
                    )
                }
            }

            let progress = min(1.0, elapsed / durationSeconds)
            self.phaseProgress = 0.60 + progress * 0.38

            if elapsed >= durationSeconds {
                break
            }
        }

        shouldContinue.set(false)

        let finalBytes = counter.read()
        let totalElapsed = Date().timeIntervalSince(startTime)
        guard finalBytes > 0, totalElapsed > 0.2 else { return false }

        if let baseBytes = rampBaselineBytes, let baseTime = rampBaselineTime,
           totalElapsed - baseTime > 1.0, finalBytes > baseBytes {
            let steadyMbps = (Double(finalBytes - baseBytes) * 8.0) / ((totalElapsed - baseTime) * 1_000_000.0)
            self.uploadMbps = steadyMbps
            self.uploadPeakMbps = max(self.uploadPeakMbps, steadyMbps)
        } else {
            let avgMbps = (Double(finalBytes) * 8.0) / (totalElapsed * 1_000_000.0)
            self.uploadMbps = avgMbps
            self.uploadPeakMbps = max(self.uploadPeakMbps, avgMbps)
        }

        return true
    }
}
