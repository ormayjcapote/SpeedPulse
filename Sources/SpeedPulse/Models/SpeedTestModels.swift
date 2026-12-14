import Foundation

enum TestPhase: Equatable {
    case idle
    case connecting
    case ping
    case download
    case upload
    case completed
    case cancelled
    case failed(String)

    var isRunning: Bool {
        switch self {
        case .connecting, .ping, .download, .upload:
            return true
        default:
            return false
        }
    }
}

enum NetworkInterfaceType: String, Codable {
    case wifi
    case ethernet
    case cellular
    case other
    case offline

    var sfSymbol: String {
        switch self {
        case .wifi: return "wifi"
        case .ethernet: return "cable.connector.horizontal"
        case .cellular: return "antenna.radiowaves.left.and.right"
        case .other: return "network"
        case .offline: return "wifi.slash"
        }
    }

    func label(using strings: AppStrings) -> String {
        switch self {
        case .wifi: return strings.interfaceWifi
        case .ethernet: return strings.interfaceEthernet
        case .cellular: return strings.interfaceCellular
        case .other: return strings.interfaceOther
        case .offline: return strings.interfaceOffline
        }
    }
}

struct NetworkMetadata: Codable, Equatable {
    var ipAddress: String
    var isp: String
    var city: String
    var country: String
    var serverLocation: String

    static let empty = NetworkMetadata(
        ipAddress: "",
        isp: "",
        city: "",
        country: "",
        serverLocation: ""
    )

    var maskedIP: String {
        guard !ipAddress.isEmpty else { return "•••.•••.•••.•••" }
        if ipAddress.contains(".") {
            let parts = ipAddress.split(separator: ".")
            if parts.count == 4 {
                return "\(parts[0]).\(parts[1]).•••.•••"
            }
        }
        return "••••:••••:••••"
    }
}

struct SpeedSample: Identifiable, Equatable {
    let id = UUID()
    let timestamp: TimeInterval
    let mbps: Double
    let isUpload: Bool
}

struct SpeedTestResult: Identifiable, Codable, Equatable {
    let id: UUID
    let date: Date
    let downloadMbps: Double
    let downloadPeakMbps: Double
    let uploadMbps: Double
    let uploadPeakMbps: Double
    let pingMs: Double
    let minPingMs: Double
    let jitterMs: Double
    let isp: String
    let serverLocation: String
    let ipAddress: String
    let interfaceType: NetworkInterfaceType

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        downloadMbps: Double,
        downloadPeakMbps: Double,
        uploadMbps: Double,
        uploadPeakMbps: Double,
        pingMs: Double,
        minPingMs: Double,
        jitterMs: Double,
        isp: String,
        serverLocation: String,
        ipAddress: String,
        interfaceType: NetworkInterfaceType
    ) {
        self.id = id
        self.date = date
        self.downloadMbps = downloadMbps
        self.downloadPeakMbps = downloadPeakMbps
        self.uploadMbps = uploadMbps
        self.uploadPeakMbps = uploadPeakMbps
        self.pingMs = pingMs
        self.minPingMs = minPingMs
        self.jitterMs = jitterMs
        self.isp = isp
        self.serverLocation = serverLocation
        self.ipAddress = ipAddress
        self.interfaceType = interfaceType
    }
}

enum QualityLevel {
    case excellent
    case good
    case fair
    case poor

    func label(using strings: AppStrings) -> String {
        switch self {
        case .excellent: return strings.ratingExcellent
        case .good: return strings.ratingGood
        case .fair: return strings.ratingFair
        case .poor: return strings.ratingPoor
        }
    }
}

struct ConnectionQualitySummary {
    let streaming4K: QualityLevel
    let videoCalls: QualityLevel
    let gaming: QualityLevel
    let largeDownloads: QualityLevel

    static func evaluate(downloadMbps: Double, uploadMbps: Double, pingMs: Double, jitterMs: Double) -> ConnectionQualitySummary {
        let streaming: QualityLevel
        if downloadMbps >= 50 { streaming = .excellent }
        else if downloadMbps >= 25 { streaming = .good }
        else if downloadMbps >= 10 { streaming = .fair }
        else { streaming = .poor }

        let calls: QualityLevel
        if downloadMbps >= 15 && uploadMbps >= 10 && pingMs <= 50 { calls = .excellent }
        else if downloadMbps >= 8 && uploadMbps >= 4 && pingMs <= 100 { calls = .good }
        else if downloadMbps >= 3 && uploadMbps >= 1.5 { calls = .fair }
        else { calls = .poor }

        let gaming: QualityLevel
        if pingMs <= 25 && jitterMs <= 8 && downloadMbps >= 25 { gaming = .excellent }
        else if pingMs <= 55 && jitterMs <= 20 && downloadMbps >= 10 { gaming = .good }
        else if pingMs <= 100 && downloadMbps >= 5 { gaming = .fair }
        else { gaming = .poor }

        let downloads: QualityLevel
        if downloadMbps >= 200 { downloads = .excellent }
        else if downloadMbps >= 80 { downloads = .good }
        else if downloadMbps >= 25 { downloads = .fair }
        else { downloads = .poor }

        return ConnectionQualitySummary(
            streaming4K: streaming,
            videoCalls: calls,
            gaming: gaming,
            largeDownloads: downloads
        )
    }
}
