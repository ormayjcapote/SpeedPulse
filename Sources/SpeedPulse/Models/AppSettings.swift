import SwiftUI
import AppKit

enum AppLanguage: String, CaseIterable, Identifiable {
    case en = "en"
    case es = "es"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .en: return "EN"
        case .es: return "ES"
        }
    }

    var displayName: String {
        switch self {
        case .en: return "English"
        case .es: return "Español"
        }
    }

    static var defaultLanguage: AppLanguage {
        if let preferred = Locale.preferredLanguages.first?.lowercased(), preferred.hasPrefix("es") {
            return .es
        }
        return .en
    }
}

enum AppTheme: String, CaseIterable, Identifiable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }

    var iconName: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
}

enum SpeedUnit: String, CaseIterable, Identifiable {
    case mbps = "Mbps"
    case mbs = "MB/s"

    var id: String { rawValue }

    func convert(mbps value: Double) -> Double {
        switch self {
        case .mbps: return value
        case .mbs: return value / 8.0
        }
    }

    var label: String { rawValue }
}

enum DonationConfig {
    static let paypalEmail = "ormayjcapote@gmail.com"

    static func donateURL(language: AppLanguage) -> URL {
        var components = URLComponents(string: "https://www.paypal.com/donate/")!
        let itemName = language == .es
            ? "Apoyo a SpeedPulse - Test de Velocidad Gratis para Mac"
            : "Support SpeedPulse - Free Mac Internet Speed Test"
        components.queryItems = [
            URLQueryItem(name: "business", value: paypalEmail),
            URLQueryItem(name: "no_recurring", value: "0"),
            URLQueryItem(name: "item_name", value: itemName),
            URLQueryItem(name: "currency_code", value: "USD")
        ]
        return components.url ?? URL(string: "https://www.paypal.com/donate/?business=ormayjcapote%40gmail.com")!
    }

    static func openPayPal(language: AppLanguage) {
        NSWorkspace.shared.open(donateURL(language: language))
    }

    static func copyEmailToClipboard() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(paypalEmail, forType: .string)
    }
}

final class AppSettings: ObservableObject {
    private static let languageKey = "speedpulse.language"
    private static let themeKey = "speedpulse.theme"
    private static let unitKey = "speedpulse.unit"
    private static let hideIPKey = "speedpulse.hideIP"

    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Self.languageKey)
        }
    }

    @Published var theme: AppTheme {
        didSet {
            UserDefaults.standard.set(theme.rawValue, forKey: Self.themeKey)
            applyAppearance()
        }
    }

    @Published var speedUnit: SpeedUnit {
        didSet {
            UserDefaults.standard.set(speedUnit.rawValue, forKey: Self.unitKey)
        }
    }

    @Published var hideIPAddress: Bool {
        didSet {
            UserDefaults.standard.set(hideIPAddress, forKey: Self.hideIPKey)
        }
    }

    init() {
        if let savedLang = UserDefaults.standard.string(forKey: Self.languageKey),
           let parsedLang = AppLanguage(rawValue: savedLang) {
            self.language = parsedLang
        } else {
            self.language = AppLanguage.defaultLanguage
        }

        if let savedTheme = UserDefaults.standard.string(forKey: Self.themeKey),
           let parsedTheme = AppTheme(rawValue: savedTheme) {
            self.theme = parsedTheme
        } else {
            self.theme = .system
        }

        if let savedUnit = UserDefaults.standard.string(forKey: Self.unitKey),
           let parsedUnit = SpeedUnit(rawValue: savedUnit) {
            self.speedUnit = parsedUnit
        } else {
            self.speedUnit = .mbps
        }

        self.hideIPAddress = UserDefaults.standard.bool(forKey: Self.hideIPKey)
    }

    var strings: AppStrings {
        AppStrings(language: language)
    }

    func applyAppearance() {
        DispatchQueue.main.async {
            NSApp?.appearance = self.theme.nsAppearance
        }
    }
}
