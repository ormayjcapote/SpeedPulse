import SwiftUI

struct MetricsGridView: View {
    let downloadMbps: Double
    let downloadPeakMbps: Double
    let uploadMbps: Double
    let uploadPeakMbps: Double
    let pingMs: Double
    let minPingMs: Double
    let jitterMs: Double
    let phase: TestPhase
    let unit: SpeedUnit
    let metadata: NetworkMetadata
    let interfaceType: NetworkInterfaceType
    let hideIPAddress: Bool
    let strings: AppStrings
    let onToggleHideIP: () -> Void
    let onRefreshMetadata: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    private var palette: ThemePalette { ThemePalette(colorScheme: colorScheme) }

    var body: some View {
        VStack(spacing: 14) {
            // 2x2 Metric Cards
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                MetricCard(
                    title: strings.download,
                    icon: "arrow.down.circle.fill",
                    accent: palette.downloadAccent,
                    primaryValue: formatSpeed(downloadMbps),
                    unitLabel: unit.label,
                    subtitle: downloadPeakMbps > 0 ? "\(strings.peak): \(formatSpeed(downloadPeakMbps)) \(unit.label)" : "—",
                    isActive: phase == .download
                )

                MetricCard(
                    title: strings.upload,
                    icon: "arrow.up.circle.fill",
                    accent: palette.uploadAccent,
                    primaryValue: formatSpeed(uploadMbps),
                    unitLabel: unit.label,
                    subtitle: uploadPeakMbps > 0 ? "\(strings.peak): \(formatSpeed(uploadPeakMbps)) \(unit.label)" : "—",
                    isActive: phase == .upload
                )

                MetricCard(
                    title: strings.ping,
                    icon: "waveform.path.ecg",
                    accent: palette.pingAccent,
                    primaryValue: pingMs > 0 ? String(format: "%.1f", pingMs) : "—",
                    unitLabel: "ms",
                    subtitle: minPingMs > 0 ? "\(strings.minLabel): \(String(format: "%.1f", minPingMs)) ms" : "—",
                    isActive: phase == .ping
                )

                MetricCard(
                    title: strings.jitter,
                    icon: "metronome.fill",
                    accent: palette.jitterAccent,
                    primaryValue: jitterMs > 0 ? String(format: "%.1f", jitterMs) : "—",
                    unitLabel: "ms",
                    subtitle: pingMs > 0 ? jitterQualityLabel : "—",
                    isActive: phase == .ping
                )
            }

            // Connection Details Card
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(strings.connectionDetails, systemImage: "globe.americas.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(palette.primaryText)
                    Spacer()
                    Button(action: onRefreshMetadata) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(palette.secondaryText)
                            .padding(5)
                            .background(palette.gaugeTrack)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help(strings.connectionDetails)
                }

                VStack(spacing: 7) {
                    detailRow(
                        icon: "building.2.fill",
                        label: strings.ispLabel,
                        value: metadata.isp.isEmpty ? strings.unknownValue : metadata.isp
                    )
                    detailRow(
                        icon: "server.rack",
                        label: strings.serverLabel,
                        value: metadata.serverLocation.isEmpty ? "Cloudflare Edge" : metadata.serverLocation
                    )
                    HStack(spacing: 8) {
                        Image(systemName: "network")
                            .font(.system(size: 11))
                            .foregroundColor(palette.secondaryText)
                            .frame(width: 16)
                        Text(strings.ipAddressLabel)
                            .font(.system(size: 11.5))
                            .foregroundColor(palette.secondaryText)
                        Spacer()
                        Text(
                            metadata.ipAddress.isEmpty
                                ? strings.unknownValue
                                : (hideIPAddress ? metadata.maskedIP : metadata.ipAddress)
                        )
                        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                        .foregroundColor(palette.primaryText)
                        .textSelection(.enabled)

                        Button(action: onToggleHideIP) {
                            Image(systemName: hideIPAddress ? "eye.slash" : "eye")
                                .font(.system(size: 11))
                                .foregroundColor(palette.secondaryText)
                        }
                        .buttonStyle(.plain)
                        .help(hideIPAddress ? strings.showIPTooltip : strings.hideIPTooltip)
                    }

                    detailRow(
                        icon: interfaceType.sfSymbol,
                        label: strings.interfaceLabel,
                        value: interfaceType.label(using: strings)
                    )
                }
            }
            .padding(14)
            .background(palette.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(palette.cardBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: palette.cardShadow, radius: 10, x: 0, y: 4)

            // Connection Capabilities Summary (appears when test completed or has valid numbers)
            if downloadMbps > 0 && pingMs > 0 {
                let quality = ConnectionQualitySummary.evaluate(
                    downloadMbps: downloadMbps,
                    uploadMbps: uploadMbps,
                    pingMs: pingMs,
                    jitterMs: jitterMs
                )

                VStack(alignment: .leading, spacing: 9) {
                    Text(strings.qualityTitle)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(palette.secondaryText)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        capabilityBadge(icon: "tv.fill", title: strings.qualityStreaming4K, level: quality.streaming4K)
                        capabilityBadge(icon: "video.fill", title: strings.qualityVideoCalls, level: quality.videoCalls)
                        capabilityBadge(icon: "gamecontroller.fill", title: strings.qualityGaming, level: quality.gaming)
                        capabilityBadge(icon: "icloud.and.arrow.down.fill", title: strings.qualityLargeFiles, level: quality.largeDownloads)
                    }
                }
                .padding(13)
                .background(palette.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(palette.cardBorder, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: palette.cardShadow, radius: 8, x: 0, y: 3)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
    }

    private func detailRow(icon: String, label: String, value: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundColor(palette.secondaryText)
                .frame(width: 16)
            Text(label)
                .font(.system(size: 11.5))
                .foregroundColor(palette.secondaryText)
            Spacer()
            Text(value)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(palette.primaryText)
                .lineLimit(1)
                .truncationMode(.tail)
        }
    }

    private func capabilityBadge(icon: String, title: String, level: QualityLevel) -> some View {
        let color = palette.qualityColor(level)
        return HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(color)
                .frame(width: 22, height: 22)
                .background(color.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(palette.primaryText)
                    .lineLimit(1)
                Text(level.label(using: strings))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(color)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(palette.elevatedSurface.opacity(0.7))
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private var jitterQualityLabel: String {
        if jitterMs <= 5 { return strings.ratingExcellent }
        if jitterMs <= 15 { return strings.ratingGood }
        if jitterMs <= 30 { return strings.ratingFair }
        return strings.ratingPoor
    }

    private func formatSpeed(_ mbps: Double) -> String {
        guard mbps > 0 else { return "—" }
        let val = unit.convert(mbps: mbps)
        if val >= 100 { return String(format: "%.0f", val) }
        if val >= 10 { return String(format: "%.1f", val) }
        return String(format: "%.2f", val)
    }
}

private struct MetricCard: View {
    let title: String
    let icon: String
    let accent: Color
    let primaryValue: String
    let unitLabel: String
    let subtitle: String
    let isActive: Bool

    @Environment(\.colorScheme) private var colorScheme
    private var palette: ThemePalette { ThemePalette(colorScheme: colorScheme) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(accent)
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(palette.secondaryText)
                Spacer()
                if isActive {
                    Circle()
                        .fill(accent)
                        .frame(width: 7, height: 7)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(primaryValue)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(palette.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text(unitLabel)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(palette.secondaryText)
            }

            Text(subtitle)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundColor(palette.secondaryText.opacity(0.85))
                .lineLimit(1)
        }
        .padding(14)
        .background(palette.cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isActive ? accent.opacity(0.75) : palette.cardBorder, lineWidth: isActive ? 1.5 : 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: isActive ? accent.opacity(0.18) : palette.cardShadow, radius: isActive ? 12 : 8, x: 0, y: 4)
        .animation(.easeInOut(duration: 0.2), value: isActive)
    }
}
