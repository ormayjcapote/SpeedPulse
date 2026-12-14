import SwiftUI

struct DonateSheetView: View {
    let language: AppLanguage
    let strings: AppStrings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var copied = false

    private var palette: ThemePalette { ThemePalette(colorScheme: colorScheme) }

    var body: some View {
        VStack(spacing: 18) {
            // Emblem
            ZStack {
                Circle()
                    .fill(palette.paypalGradient)
                    .frame(width: 60, height: 60)
                    .shadow(color: Color(red: 0.0, green: 0.44, blue: 0.73).opacity(0.35), radius: 12, x: 0, y: 6)

                Image(systemName: "heart.fill")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.white)
            }

            VStack(spacing: 6) {
                Text(strings.supportTitle)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(palette.primaryText)

                Text(strings.supportSubtitle)
                    .font(.system(size: 13))
                    .foregroundColor(palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // PayPal Account Box
            VStack(alignment: .leading, spacing: 6) {
                Text(strings.paypalAccountLabel.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.8)
                    .foregroundColor(palette.secondaryText)

                HStack {
                    Image(systemName: "envelope.fill")
                        .font(.system(size: 13))
                        .foregroundColor(Color(red: 0.0, green: 0.44, blue: 0.73))

                    Text(DonationConfig.paypalEmail)
                        .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(palette.primaryText)
                        .textSelection(.enabled)

                    Spacer()

                    Button(action: copyEmail) {
                        HStack(spacing: 4) {
                            Image(systemName: copied ? "checkmark" : "doc.on.doc")
                                .font(.system(size: 11, weight: .semibold))
                            Text(copied ? strings.copiedFeedback : strings.copyEmailButton)
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .foregroundColor(copied ? palette.pingAccent : palette.primaryText)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(palette.gaugeTrack)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(13)
            .background(palette.elevatedSurface)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(palette.cardBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            // Primary PayPal Action
            Button(action: {
                DonationConfig.openPayPal(language: language)
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "creditcard.fill")
                        .font(.system(size: 14, weight: .semibold))
                    Text(strings.openPayPalButton)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(palette.paypalGradient)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .shadow(color: Color(red: 0.0, green: 0.35, blue: 0.68).opacity(0.35), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(.plain)

            Button(action: { dismiss() }) {
                Text(strings.closeButton)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(palette.secondaryText)
            }
            .buttonStyle(.plain)
        }
        .padding(24)
        .frame(width: 430)
        .background(palette.windowBackground)
    }

    private func copyEmail() {
        DonationConfig.copyEmailToClipboard()
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            copied = false
        }
    }
}
