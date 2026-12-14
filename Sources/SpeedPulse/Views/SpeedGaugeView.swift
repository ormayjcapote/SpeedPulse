import SwiftUI

struct SpeedGaugeView: View {
    let speedMbps: Double
    let unit: SpeedUnit
    let phase: TestPhase
    let progress: Double
    let downloadSamples: [SpeedSample]
    let uploadSamples: [SpeedSample]
    let strings: AppStrings
    let onToggleUnit: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    private var palette: ThemePalette { ThemePalette(colorScheme: colorScheme) }

    // Non-linear scale anchors in Mbps for natural visual deflection at all internet tiers
    private let scaleStopsMbps: [Double] = [0, 5, 10, 25, 50, 100, 250, 500, 1000]
    private let startAngleDeg: Double = 145
    private let sweepAngleDeg: Double = 250

    private var normalizedValue: Double {
        let clamped = max(0, speedMbps)
        if clamped <= 0 { return 0 }
        guard let last = scaleStopsMbps.last, clamped < last else { return 1.0 }

        let segments = Double(scaleStopsMbps.count - 1)
        for i in 0..<(scaleStopsMbps.count - 1) {
            let low = scaleStopsMbps[i]
            let high = scaleStopsMbps[i + 1]
            if clamped >= low && clamped <= high {
                let frac = (clamped - low) / (high - low)
                return (Double(i) + frac) / segments
            }
        }
        return 1.0
    }

    private var activeGradientColors: [Color] {
        switch phase {
        case .upload:
            return [palette.uploadSecondary, palette.uploadAccent]
        case .ping, .connecting:
            return [palette.pingAccent, palette.downloadAccent]
        case .failed:
            return [Color.red.opacity(0.85), Color.orange]
        default:
            return [palette.downloadSecondary, palette.downloadAccent]
        }
    }

    private var activeColor: Color {
        switch phase {
        case .upload: return palette.uploadAccent
        case .ping, .connecting: return palette.pingAccent
        case .failed: return Color.red
        default: return palette.downloadAccent
        }
    }

    private var phaseLabel: String {
        switch phase {
        case .idle: return strings.phaseIdle
        case .connecting: return strings.phaseConnecting
        case .ping: return strings.phasePing
        case .download: return strings.phaseDownload
        case .upload: return strings.phaseUpload
        case .completed: return strings.phaseCompleted
        case .cancelled: return strings.phaseCancelled
        case .failed(let message): return message
        }
    }

    private var displaySpeed: String {
        let converted = unit.convert(mbps: speedMbps)
        if converted >= 100 {
            return String(format: "%.0f", converted)
        } else if converted >= 10 {
            return String(format: "%.1f", converted)
        } else {
            return String(format: "%.2f", converted)
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                // Soft ambient radial glow behind active gauge
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                activeColor.opacity(phase.isRunning ? 0.16 : 0.07),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 20,
                            endRadius: 145
                        )
                    )
                    .frame(width: 280, height: 280)
                    .animation(.easeInOut(duration: 0.4), value: phase)

                // Gauge Canvas: ticks, background arc, active progress arc, indicator knob
                Canvas { context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2 + 12)
                    let radius = min(size.width, size.height) * 0.42
                    let lineWidth: CGFloat = 15

                    // Background track arc
                    var trackPath = Path()
                    trackPath.addArc(
                        center: center,
                        radius: radius,
                        startAngle: .degrees(startAngleDeg),
                        endAngle: .degrees(startAngleDeg + sweepAngleDeg),
                        clockwise: false
                    )
                    context.stroke(
                        trackPath,
                        with: .color(palette.gaugeTrack),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )

                    // Tick marks
                    let totalTicks = 32
                    for tick in 0...totalTicks {
                        let frac = Double(tick) / Double(totalTicks)
                        let angleRad = (startAngleDeg + sweepAngleDeg * frac) * .pi / 180.0
                        let isMajor = tick % 4 == 0
                        let innerR = radius + (isMajor ? 14 : 15)
                        let outerR = radius + (isMajor ? 23 : 19)

                        let p1 = CGPoint(
                            x: center.x + CGFloat(cos(angleRad)) * innerR,
                            y: center.y + CGFloat(sin(angleRad)) * innerR
                        )
                        let p2 = CGPoint(
                            x: center.x + CGFloat(cos(angleRad)) * outerR,
                            y: center.y + CGFloat(sin(angleRad)) * outerR
                        )

                        var tickPath = Path()
                        tickPath.move(to: p1)
                        tickPath.addLine(to: p2)

                        let isLit = frac <= normalizedValue && normalizedValue > 0.005
                        context.stroke(
                            tickPath,
                            with: .color(isLit ? activeColor.opacity(0.95) : palette.secondaryText.opacity(isMajor ? 0.42 : 0.22)),
                            style: StrokeStyle(lineWidth: isMajor ? 2.0 : 1.1, lineCap: .round)
                        )
                    }

                    // Active value arc
                    if normalizedValue > 0.003 {
                        let endDeg = startAngleDeg + sweepAngleDeg * normalizedValue
                        var activePath = Path()
                        activePath.addArc(
                            center: center,
                            radius: radius,
                            startAngle: .degrees(startAngleDeg),
                            endAngle: .degrees(endDeg),
                            clockwise: false
                        )

                        // Soft glow stroke
                        context.stroke(
                            activePath,
                            with: .color(activeColor.opacity(palette.isDark ? 0.30 : 0.18)),
                            style: StrokeStyle(lineWidth: lineWidth + 8, lineCap: .round)
                        )

                        // Primary gradient stroke
                        let gradient = Gradient(colors: activeGradientColors)
                        context.stroke(
                            activePath,
                            with: .linearGradient(
                                gradient,
                                startPoint: CGPoint(x: center.x - radius, y: center.y + radius * 0.5),
                                endPoint: CGPoint(x: center.x + radius, y: center.y - radius * 0.5)
                            ),
                            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                        )

                        // Glowing tip dot
                        let tipRad = endDeg * .pi / 180.0
                        let tipCenter = CGPoint(
                            x: center.x + CGFloat(cos(tipRad)) * radius,
                            y: center.y + CGFloat(sin(tipRad)) * radius
                        )
                        let dotRect = CGRect(x: tipCenter.x - 6, y: tipCenter.y - 6, width: 12, height: 12)
                        context.fill(Path(ellipseIn: dotRect), with: .color(.white))
                        context.stroke(Path(ellipseIn: dotRect), with: .color(activeColor), lineWidth: 2.5)
                    }
                }
                .frame(width: 290, height: 248)
                .animation(.easeOut(duration: 0.18), value: normalizedValue)

                // Scale numbers placed around the arc
                ForEach(Array(scaleStopsMbps.enumerated()), id: \.offset) { index, stopMbps in
                    let frac = Double(index) / Double(scaleStopsMbps.count - 1)
                    let angleRad = (startAngleDeg + sweepAngleDeg * frac) * .pi / 180.0
                    let labelRadius: CGFloat = 135
                    let xOffset = CGFloat(cos(angleRad)) * labelRadius
                    let yOffset = CGFloat(sin(angleRad)) * labelRadius + 12

                    let displayStop = unit.convert(mbps: stopMbps)
                    let labelText: String = {
                        if displayStop >= 1000 { return "1G" }
                        if displayStop == floor(displayStop) { return "\(Int(displayStop))" }
                        return String(format: "%.1f", displayStop)
                    }()

                    Text(labelText)
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundColor(palette.secondaryText.opacity(0.85))
                        .offset(x: xOffset, y: yOffset)
                }

                // Center digital speed readout
                VStack(spacing: 4) {
                    if phase == .download || phase == .upload {
                        HStack(spacing: 4) {
                            Image(systemName: phase == .download ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text(phase == .download ? strings.download.uppercased() : strings.upload.uppercased())
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .tracking(0.8)
                        }
                        .foregroundColor(activeColor)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(activeColor.opacity(0.14))
                        .clipShape(Capsule())
                    } else {
                        Spacer().frame(height: 18)
                    }

                    Text(displaySpeed)
                        .font(.system(size: 52, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(palette.primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    Button(action: onToggleUnit) {
                        HStack(spacing: 4) {
                            Text(unit.label)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.system(size: 9, weight: .semibold))
                                .opacity(0.7)
                        }
                        .foregroundColor(palette.secondaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(palette.gaugeTrack)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .help("Mbps / MB/s")
                }
                .offset(y: 16)
            }
            .frame(height: 252)

            // Status & Phase Progress Bar
            VStack(spacing: 6) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(statusDotColor)
                        .frame(width: 7, height: 7)
                    Text(phaseLabel)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(isErrorPhase ? Color.red : palette.secondaryText)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                }

                // Slim progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(palette.gaugeTrack)
                            .frame(height: 4)

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: activeGradientColors,
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(0, geo.size.width * CGFloat(min(1, max(0, progress)))), height: 4)
                            .animation(.easeOut(duration: 0.2), value: progress)
                    }
                }
                .frame(width: 240, height: 4)
                .opacity(phase.isRunning || phase == .completed ? 1 : 0.35)
            }

            // Live Throughput Sparkline
            ThroughputSparklineView(
                downloadSamples: downloadSamples,
                uploadSamples: uploadSamples,
                unit: unit,
                strings: strings
            )
        }
    }

    private var isErrorPhase: Bool {
        if case .failed = phase { return true }
        return false
    }

    private var statusDotColor: Color {
        switch phase {
        case .idle: return palette.secondaryText.opacity(0.5)
        case .connecting, .ping: return palette.pingAccent
        case .download: return palette.downloadAccent
        case .upload: return palette.uploadAccent
        case .completed: return palette.pingAccent
        case .cancelled: return palette.jitterAccent
        case .failed: return Color.red
        }
    }
}

struct ThroughputSparklineView: View {
    let downloadSamples: [SpeedSample]
    let uploadSamples: [SpeedSample]
    let unit: SpeedUnit
    let strings: AppStrings

    @Environment(\.colorScheme) private var colorScheme
    private var palette: ThemePalette { ThemePalette(colorScheme: colorScheme) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(strings.liveGraphTitle)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(palette.secondaryText)
                Spacer()
                HStack(spacing: 10) {
                    legendDot(color: palette.downloadAccent, label: strings.download)
                    legendDot(color: palette.uploadAccent, label: strings.upload)
                }
            }

            Canvas { context, size in
                let maxDown = downloadSamples.map(\.mbps).max() ?? 0
                let maxUp = uploadSamples.map(\.mbps).max() ?? 0
                let peak = max(10.0, max(maxDown, maxUp) * 1.15)

                // Horizontal grid lines
                for i in 1...2 {
                    let y = size.height * CGFloat(i) / 3.0
                    var grid = Path()
                    grid.move(to: CGPoint(x: 0, y: y))
                    grid.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(grid, with: .color(palette.cardBorder), style: StrokeStyle(lineWidth: 0.7, dash: [3, 3]))
                }

                drawCurve(
                    samples: downloadSamples,
                    peak: peak,
                    color: palette.downloadAccent,
                    in: size,
                    context: &context
                )
                drawCurve(
                    samples: uploadSamples,
                    peak: peak,
                    color: palette.uploadAccent,
                    in: size,
                    context: &context
                )
            }
            .frame(height: 46)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(palette.elevatedSurface.opacity(0.65))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(palette.cardBorder, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .frame(maxWidth: 380)
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(palette.secondaryText)
        }
    }

    private func drawCurve(
        samples: [SpeedSample],
        peak: Double,
        color: Color,
        in size: CGSize,
        context: inout GraphicsContext
    ) {
        guard samples.count >= 2 else { return }

        let count = samples.count
        var linePath = Path()
        var fillPath = Path()

        for (index, sample) in samples.enumerated() {
            let x = size.width * CGFloat(index) / CGFloat(max(1, count - 1))
            let ratio = min(1.0, max(0.0, sample.mbps / peak))
            let y = size.height - CGFloat(ratio) * (size.height - 6) - 3

            let point = CGPoint(x: x, y: y)
            if index == 0 {
                linePath.move(to: point)
                fillPath.move(to: CGPoint(x: x, y: size.height))
                fillPath.addLine(to: point)
            } else {
                linePath.addLine(to: point)
                fillPath.addLine(to: point)
            }
        }

        fillPath.addLine(to: CGPoint(x: size.width, y: size.height))
        fillPath.closeSubpath()

        context.fill(
            fillPath,
            with: .linearGradient(
                Gradient(colors: [color.opacity(0.24), color.opacity(0.01)]),
                startPoint: CGPoint(x: 0, y: 0),
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
        context.stroke(
            linePath,
            with: .color(color),
            style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
        )
    }
}
