import SwiftUI

struct ThemePalette {
    let colorScheme: ColorScheme

    var isDark: Bool { colorScheme == .dark }

    var windowBackground: LinearGradient {
        if isDark {
            return LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.08, blue: 0.13),
                    Color(red: 0.08, green: 0.11, blue: 0.17)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [
                    Color(red: 0.95, green: 0.96, blue: 0.99),
                    Color(red: 0.91, green: 0.94, blue: 0.98)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    var cardBackground: Color {
        isDark
            ? Color(red: 0.11, green: 0.15, blue: 0.22).opacity(0.92)
            : Color.white.opacity(0.92)
    }

    var elevatedSurface: Color {
        isDark
            ? Color(red: 0.14, green: 0.19, blue: 0.28)
            : Color(red: 0.97, green: 0.98, blue: 1.0)
    }

    var cardBorder: Color {
        isDark
            ? Color.white.opacity(0.09)
            : Color.black.opacity(0.07)
    }

    var cardShadow: Color {
        isDark
            ? Color.black.opacity(0.32)
            : Color(red: 0.10, green: 0.18, blue: 0.35).opacity(0.07)
    }

    var primaryText: Color {
        isDark ? Color.white : Color(red: 0.09, green: 0.12, blue: 0.19)
    }

    var secondaryText: Color {
        isDark ? Color(red: 0.65, green: 0.72, blue: 0.83) : Color(red: 0.38, green: 0.44, blue: 0.54)
    }

    var gaugeTrack: Color {
        isDark ? Color.white.opacity(0.09) : Color.black.opacity(0.07)
    }

    var downloadAccent: Color {
        isDark ? Color(red: 0.14, green: 0.78, blue: 0.98) : Color(red: 0.02, green: 0.52, blue: 0.88)
    }

    var downloadSecondary: Color {
        isDark ? Color(red: 0.24, green: 0.52, blue: 1.0) : Color(red: 0.14, green: 0.38, blue: 0.92)
    }

    var uploadAccent: Color {
        isDark ? Color(red: 0.68, green: 0.48, blue: 1.0) : Color(red: 0.49, green: 0.23, blue: 0.93)
    }

    var uploadSecondary: Color {
        isDark ? Color(red: 0.92, green: 0.42, blue: 0.78) : Color(red: 0.72, green: 0.24, blue: 0.78)
    }

    var pingAccent: Color {
        isDark ? Color(red: 0.20, green: 0.86, blue: 0.62) : Color(red: 0.05, green: 0.62, blue: 0.43)
    }

    var jitterAccent: Color {
        isDark ? Color(red: 0.99, green: 0.74, blue: 0.25) : Color(red: 0.85, green: 0.48, blue: 0.04)
    }

    var paypalGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 0.00, green: 0.44, blue: 0.73),
                Color(red: 0.00, green: 0.24, blue: 0.58)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    func qualityColor(_ level: QualityLevel) -> Color {
        switch level {
        case .excellent: return pingAccent
        case .good: return downloadAccent
        case .fair: return jitterAccent
        case .poor: return Color(red: 0.93, green: 0.33, blue: 0.33)
        }
    }
}
