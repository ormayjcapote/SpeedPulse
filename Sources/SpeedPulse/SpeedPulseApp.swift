import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@main
struct SpeedPulseApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var settings = AppSettings()
    @StateObject private var engine = SpeedTestEngine()
    @StateObject private var historyStore = HistoryStore()

    var body: some Scene {
        WindowGroup {
            ContentView(
                settings: settings,
                engine: engine,
                historyStore: historyStore
            )
            .preferredColorScheme(settings.theme.colorScheme)
        }
        .windowStyle(.titleBar)
        .defaultSize(width: 900, height: 640)
        .commands {
            CommandGroup(replacing: .newItem) {}

            CommandMenu(settings.language == .es ? "Prueba" : "Test") {
                Button(engine.phase.isRunning ? settings.strings.menuStopTest : settings.strings.menuRunTest) {
                    engine.startTest(strings: settings.strings) { result in
                        historyStore.add(result)
                    }
                }
                .keyboardShortcut("r", modifiers: .command)

                Divider()

                Picker(settings.language == .es ? "Idioma" : "Language", selection: $settings.language) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.displayName).tag(lang)
                    }
                }

                Picker(settings.language == .es ? "Tema" : "Theme", selection: $settings.theme) {
                    Text(settings.strings.themeSystem).tag(AppTheme.system)
                    Text(settings.strings.themeLight).tag(AppTheme.light)
                    Text(settings.strings.themeDark).tag(AppTheme.dark)
                }

                Divider()

                Button(settings.strings.menuDonate) {
                    DonationConfig.openPayPal(language: settings.language)
                }
            }
        }
    }
}
