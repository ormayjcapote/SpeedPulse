import SwiftUI

struct HistoryView: View {
    @ObservedObject var store: HistoryStore
    let unit: SpeedUnit
    let strings: AppStrings

    @State private var showClearConfirmation = false
    @Environment(\.colorScheme) private var colorScheme
    private var palette: ThemePalette { ThemePalette(colorScheme: colorScheme) }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    var body: some View {
        VStack(spacing: 14) {
            // Header bar with Export / Clear
            HStack {
                Text(strings.historyTitle)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(palette.primaryText)

                Spacer()

                if !store.results.isEmpty {
                    Button(action: { store.exportCSV() }) {
                        Label(strings.exportCSV, systemImage: "square.and.arrow.up")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(palette.primaryText)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(palette.cardBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(palette.cardBorder, lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button(action: { showClearConfirmation = true }) {
                        Label(strings.clearHistory, systemImage: "trash")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Color.red.opacity(0.9))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Color.red.opacity(0.09))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(Color.red.opacity(0.22), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            // Summary Stats Strip
            HStack(spacing: 12) {
                summaryPill(
                    title: strings.totalTests,
                    value: "\(store.results.count)",
                    unitText: "",
                    color: palette.primaryText
                )
                summaryPill(
                    title: strings.bestDownload,
                    value: store.bestDownloadMbps > 0 ? formatSpeed(store.bestDownloadMbps) : "—",
                    unitText: unit.label,
                    color: palette.downloadAccent
                )
                summaryPill(
                    title: strings.bestUpload,
                    value: store.bestUploadMbps > 0 ? formatSpeed(store.bestUploadMbps) : "—",
                    unitText: unit.label,
                    color: palette.uploadAccent
                )
                summaryPill(
                    title: strings.averagePing,
                    value: store.averagePingMs > 0 ? String(format: "%.1f", store.averagePingMs) : "—",
                    unitText: "ms",
                    color: palette.pingAccent
                )
            }

            if store.results.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 40, weight: .light))
                        .foregroundColor(palette.secondaryText.opacity(0.55))
                    Text(strings.historyEmptyTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(palette.primaryText)
                    Text(strings.historyEmptySubtitle)
                        .font(.system(size: 12.5))
                        .foregroundColor(palette.secondaryText)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 360)
                }
                Spacer()
            } else {
                // Results Table Card
                VStack(spacing: 0) {
                    // Column Headers
                    HStack(spacing: 10) {
                        Text(strings.colDate)
                            .frame(width: 150, alignment: .leading)
                        Text(strings.download)
                            .frame(width: 95, alignment: .trailing)
                        Text(strings.upload)
                            .frame(width: 95, alignment: .trailing)
                        Text(strings.ping)
                            .frame(width: 72, alignment: .trailing)
                        Text(strings.jitter)
                            .frame(width: 68, alignment: .trailing)
                        Text(strings.colNetwork)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Spacer().frame(width: 24)
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(palette.secondaryText)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(palette.elevatedSurface.opacity(0.85))

                    Divider().opacity(0.5)

                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(store.results) { item in
                                HStack(spacing: 10) {
                                    Text(Self.dateFormatter.string(from: item.date))
                                        .font(.system(size: 11.5))
                                        .foregroundColor(palette.primaryText)
                                        .frame(width: 150, alignment: .leading)
                                        .lineLimit(1)

                                    HStack(spacing: 3) {
                                        Text(formatSpeed(item.downloadMbps))
                                            .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundColor(palette.downloadAccent)
                                        Text(unit.label)
                                            .font(.system(size: 10))
                                            .foregroundColor(palette.secondaryText)
                                    }
                                    .frame(width: 95, alignment: .trailing)

                                    HStack(spacing: 3) {
                                        Text(formatSpeed(item.uploadMbps))
                                            .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundColor(palette.uploadAccent)
                                        Text(unit.label)
                                            .font(.system(size: 10))
                                            .foregroundColor(palette.secondaryText)
                                    }
                                    .frame(width: 95, alignment: .trailing)

                                    Text(String(format: "%.1f ms", item.pingMs))
                                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundColor(palette.pingAccent)
                                        .frame(width: 72, alignment: .trailing)

                                    Text(String(format: "%.1f ms", item.jitterMs))
                                        .font(.system(size: 11.5, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundColor(palette.secondaryText)
                                        .frame(width: 68, alignment: .trailing)

                                    HStack(spacing: 5) {
                                        Image(systemName: item.interfaceType.sfSymbol)
                                            .font(.system(size: 10.5))
                                            .foregroundColor(palette.secondaryText)
                                        Text(item.isp)
                                            .font(.system(size: 11.5))
                                            .foregroundColor(palette.primaryText)
                                            .lineLimit(1)
                                            .truncationMode(.tail)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                    Button(action: { store.delete(id: item.id) }) {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 13))
                                            .foregroundColor(palette.secondaryText.opacity(0.45))
                                    }
                                    .buttonStyle(.plain)
                                    .frame(width: 24)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)

                                Divider().opacity(0.35)
                            }
                        }
                    }
                }
                .background(palette.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(palette.cardBorder, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: palette.cardShadow, radius: 10, x: 0, y: 4)
            }
        }
        .alert(strings.clearConfirmTitle, isPresented: $showClearConfirmation) {
            Button(strings.cancel, role: .cancel) {}
            Button(strings.confirmDelete, role: .destructive) {
                store.clearAll()
            }
        } message: {
            Text(strings.clearConfirmMessage)
        }
    }

    private func summaryPill(title: String, value: String, unitText: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundColor(palette.secondaryText)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(color)
                if !unitText.isEmpty {
                    Text(unitText)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundColor(palette.secondaryText)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .background(palette.cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(palette.cardBorder, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func formatSpeed(_ mbps: Double) -> String {
        let val = unit.convert(mbps: mbps)
        if val >= 100 { return String(format: "%.0f", val) }
        if val >= 10 { return String(format: "%.1f", val) }
        return String(format: "%.2f", val)
    }
}
