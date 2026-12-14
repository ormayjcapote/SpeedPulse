import Foundation
import AppKit
import UniformTypeIdentifiers

@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var results: [SpeedTestResult] = []

    private let maxEntries = 200
    private let fileURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = appSupport.appendingPathComponent("SpeedPulse", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        self.fileURL = folder.appendingPathComponent("history.json")
        load()
    }

    func add(_ result: SpeedTestResult) {
        results.insert(result, at: 0)
        if results.count > maxEntries {
            results = Array(results.prefix(maxEntries))
        }
        save()
    }

    func delete(id: UUID) {
        results.removeAll { $0.id == id }
        save()
    }

    func clearAll() {
        results.removeAll()
        save()
    }

    var bestDownloadMbps: Double {
        results.map(\.downloadMbps).max() ?? 0
    }

    var bestUploadMbps: Double {
        results.map(\.uploadMbps).max() ?? 0
    }

    var averagePingMs: Double {
        guard !results.isEmpty else { return 0 }
        return results.map(\.pingMs).reduce(0, +) / Double(results.count)
    }

    func exportCSV() {
        guard !results.isEmpty else { return }

        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType.commaSeparatedText]
        panel.nameFieldStringValue = "SpeedPulse_History.csv"
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK, let destination = panel.url else { return }

        let formatter = ISO8601DateFormatter()
        var lines: [String] = [
            "Date,Download_Mbps,Download_Peak_Mbps,Upload_Mbps,Upload_Peak_Mbps,Ping_ms,Min_Ping_ms,Jitter_ms,ISP,Server,Interface"
        ]

        for item in results {
            let escapedISP = item.isp.replacingOccurrences(of: "\"", with: "\"\"")
            let escapedServer = item.serverLocation.replacingOccurrences(of: "\"", with: "\"\"")
            let row = [
                formatter.string(from: item.date),
                String(format: "%.2f", item.downloadMbps),
                String(format: "%.2f", item.downloadPeakMbps),
                String(format: "%.2f", item.uploadMbps),
                String(format: "%.2f", item.uploadPeakMbps),
                String(format: "%.1f", item.pingMs),
                String(format: "%.1f", item.minPingMs),
                String(format: "%.1f", item.jitterMs),
                "\"\(escapedISP)\"",
                "\"\(escapedServer)\"",
                item.interfaceType.rawValue
            ].joined(separator: ",")
            lines.append(row)
        }

        let csvContent = lines.joined(separator: "\n")
        try? csvContent.write(to: destination, atomically: true, encoding: .utf8)
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([SpeedTestResult].self, from: data) {
            self.results = decoded
        }
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(results) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}
