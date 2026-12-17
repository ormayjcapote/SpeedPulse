import SwiftUI

enum MainTab: String, CaseIterable, Identifiable {
    case speedTest
    case history

    var id: String { rawValue }
}

struct ContentView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var engine: SpeedTestEngine
    @ObservedObject var historyStore: HistoryStore

    @State private var selectedTab: MainTab = .speedTest
    @State private var showDonateSheet: Bool = false
    @State private var isHoveringStartButton: Bool = false
    @State private var isHoveringDonateButton: Bool = false

    @Environment(\.colorScheme) private var colorScheme
    private var palette: ThemePalette { ThemePalette(colorScheme: colorScheme) }
    private var strings: AppStrings { settings.strings }

    var body: some View {
        ZStack {
            palette.windowBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                    .padding(.bottom, 12)

                Divider()
                    .opacity(palette.isDark ? 0.22 : 0.45)

                // Main Content
                Group {
                    if selectedTab == .speedTest {
                        speedTestDashboard
                    } else {
                        HistoryView(
                            store: historyStore,
                            unit: settings.speedUnit,
                            strings: strings
                        )
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Divider()
                    .opacity(palette.isDark ? 0.22 : 0.45)

                footerBar
                    .padding(.horizontal, 20)
                    .padding(.vertical, 11)
            }
        }
        .frame(minWidth: 820, minHeight: 610)
        .sheet(isPresented: $showDonateSheet) {
            DonateSheetView(language: settings.language, strings: strings)
                .preferredColorScheme(settings.theme.colorScheme)
        }
        .onAppear {
            settings.applyAppearance()
        }
    }

    // MARK: - Top Header Bar
    private var headerBar: some View {
        HStack(spacing: 14) {
            // Brand emblem + FREE badge
            HStack(spacing: 10) {
                if let appIcon = NSApp.applicationIconImage {
                    Image(nsImage: appIcon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 38, height: 38)
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [palette.downloadSecondary, palette.downloadAccent],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 34, height: 34)
                            .shadow(color: palette.downloadAccent.opacity(0.3), radius: 6, x: 0, y: 3)

                        Image(systemName: "speedometer")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(strings.appName)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(palette.primaryText)

                        Text(strings.freeBadge)
                            .font(.system(size: 9, weight: .heavy, design: .rounded))
                            .tracking(0.5)
                            .foregroundColor(palette.pingAccent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(palette.pingAccent.opacity(0.15))
                            .clipShape(Capsule())
                    }

                    HStack(spacing: 4) {
                        Image(systemName: engine.interfaceType.sfSymbol)
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundColor(engine.interfaceType == .offline ? .red : palette.pingAccent)
                        Text(engine.interfaceType.label(using: strings))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(palette.secondaryText)
                    }
                }
            }

            Spacer()

            // Center Segmented Tabs
            HStack(spacing: 3) {
                tabButton(tab: .speedTest, icon: "gauge", title: strings.tabSpeedTest)
                tabButton(
                    tab: .history,
                    icon: "clock.arrow.circlepath",
                    title: historyStore.results.isEmpty
                        ? strings.tabHistory
                        : "\(strings.tabHistory) (\(historyStore.results.count))"
                )
            }
            .padding(3)
            .background(palette.gaugeTrack)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            Spacer()

            // Right Controls: Language Toggle & Theme Picker
            HStack(spacing: 10) {
                // Language EN / ES
                HStack(spacing: 2) {
                    ForEach(AppLanguage.allCases) { lang in
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                settings.language = lang
                            }
                        }) {
                            Text(lang.shortLabel)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(settings.language == lang ? .white : palette.secondaryText)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(
                                    settings.language == lang
                                        ? AnyShapeStyle(palette.downloadAccent)
                                        : AnyShapeStyle(Color.clear)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2.5)
                .background(palette.gaugeTrack)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .help(strings.languageTooltip)

                // Theme System / Light / Dark
                HStack(spacing: 2) {
                    ForEach(AppTheme.allCases) { mode in
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                settings.theme = mode
                            }
                        }) {
                            Image(systemName: mode.iconName)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundColor(settings.theme == mode ? palette.primaryText : palette.secondaryText)
                                .frame(width: 26, height: 24)
                                .background(
                                    settings.theme == mode
                                        ? palette.cardBackground
                                        : Color.clear
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                .shadow(color: settings.theme == mode ? palette.cardShadow : .clear, radius: 2, y: 1)
                        }
                        .buttonStyle(.plain)
                        .help(themeTitle(for: mode))
                    }
                }
                .padding(2.5)
                .background(palette.gaugeTrack)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .help(strings.themeTooltip)
            }
        }
    }

    private func tabButton(tab: MainTab, icon: String, title: String) -> some View {
        let isSelected = selectedTab == tab
        return Button(action: {
            withAnimation(.easeInOut(duration: 0.18)) {
                selectedTab = tab
            }
        }) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 11.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundColor(isSelected ? palette.primaryText : palette.secondaryText)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isSelected ? palette.cardBackground : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .shadow(color: isSelected ? palette.cardShadow : .clear, radius: 3, y: 1)
        }
        .buttonStyle(.plain)
    }

    private func themeTitle(for theme: AppTheme) -> String {
        switch theme {
        case .system: return strings.themeSystem
        case .light: return strings.themeLight
        case .dark: return strings.themeDark
        }
    }

    // MARK: - Speed Test Dashboard
    private var speedTestDashboard: some View {
        HStack(alignment: .center, spacing: 22) {
            // Left Hero Column: Gauge + Sparkline + Start/Stop CTA
            VStack(spacing: 16) {
                SpeedGaugeView(
                    speedMbps: engine.currentSpeedMbps,
                    unit: settings.speedUnit,
                    phase: engine.phase,
                    progress: engine.phaseProgress,
                    downloadSamples: engine.downloadSamples,
                    uploadSamples: engine.uploadSamples,
                    strings: strings,
                    onToggleUnit: {
                        settings.speedUnit = settings.speedUnit == .mbps ? .mbs : .mbps
                    }
                )

                // Primary Start / Stop Action Button
                Button(action: toggleTest) {
                    HStack(spacing: 9) {
                        Image(systemName: engine.phase.isRunning ? "stop.fill" : "play.fill")
                            .font(.system(size: 14, weight: .bold))
                        Text(primaryButtonTitle)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.white)
                    .frame(width: 230, height: 44)
                    .background(
                        Group {
                            if engine.phase.isRunning {
                                LinearGradient(
                                    colors: [Color(red: 0.90, green: 0.25, blue: 0.28), Color(red: 0.78, green: 0.16, blue: 0.22)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            } else {
                                LinearGradient(
                                    colors: [palette.downloadSecondary, palette.downloadAccent],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            }
                        }
                    )
                    .clipShape(Capsule())
                    .shadow(
                        color: (engine.phase.isRunning ? Color.red : palette.downloadAccent)
                            .opacity(isHoveringStartButton ? 0.45 : 0.28),
                        radius: isHoveringStartButton ? 14 : 9,
                        x: 0,
                        y: 5
                    )
                    .scaleEffect(isHoveringStartButton ? 1.02 : 1.0)
                    .animation(.easeOut(duration: 0.15), value: isHoveringStartButton)
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    isHoveringStartButton = hovering
                }
                .keyboardShortcut("r", modifiers: .command)
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(palette.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(palette.cardBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: palette.cardShadow, radius: 14, x: 0, y: 6)

            // Right Metrics & Details Column
            ScrollView(.vertical, showsIndicators: false) {
                MetricsGridView(
                    downloadMbps: engine.downloadMbps,
                    downloadPeakMbps: engine.downloadPeakMbps,
                    uploadMbps: engine.uploadMbps,
                    uploadPeakMbps: engine.uploadPeakMbps,
                    pingMs: engine.pingMs,
                    minPingMs: engine.minPingMs,
                    jitterMs: engine.jitterMs,
                    phase: engine.phase,
                    unit: settings.speedUnit,
                    metadata: engine.metadata,
                    interfaceType: engine.interfaceType,
                    hideIPAddress: settings.hideIPAddress,
                    strings: strings,
                    onToggleHideIP: {
                        settings.hideIPAddress.toggle()
                    },
                    onRefreshMetadata: {
                        Task { await engine.fetchNetworkMetadata() }
                    }
                )
            }
            .frame(width: 345)
        }
    }

    private var primaryButtonTitle: String {
        if engine.phase.isRunning {
            return strings.stopTest
        }
        if engine.phase == .completed {
            return strings.testAgain
        }
        return strings.startTest
    }

    private func toggleTest() {
        engine.startTest(strings: strings) { result in
            historyStore.add(result)
        }
    }

    // MARK: - Bottom Footer Bar with PayPal Donation Button
    private var footerBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 12))
                    .foregroundColor(palette.pingAccent)
                Text(strings.freeFooter)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(palette.secondaryText)
            }

            Spacer()

            HStack(spacing: 8) {
                // Direct 1-click PayPal Donation Button
                Button(action: {
                    DonationConfig.openPayPal(language: settings.language)
                }) {
                    HStack(spacing: 7) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Color(red: 1.0, green: 0.85, blue: 0.28))

                        Text(strings.donateButton)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(.white)

                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 7)
                    .background(palette.paypalGradient)
                    .clipShape(Capsule())
                    .shadow(
                        color: Color(red: 0.0, green: 0.44, blue: 0.73).opacity(isHoveringDonateButton ? 0.42 : 0.24),
                        radius: isHoveringDonateButton ? 9 : 5,
                        x: 0,
                        y: 3
                    )
                    .scaleEffect(isHoveringDonateButton ? 1.02 : 1.0)
                    .animation(.easeOut(duration: 0.14), value: isHoveringDonateButton)
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    isHoveringDonateButton = hovering
                }
                .help(strings.donateTooltip)

                // Support / Copy PayPal Email Details Button
                Button(action: { showDonateSheet = true }) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(palette.secondaryText)
                        .frame(width: 28, height: 28)
                        .background(palette.gaugeTrack)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .help(strings.donateTooltip)
            }
        }
    }
}
