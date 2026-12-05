import SwiftUI

enum AppTheme {
    static let background = Color("AppBackground")
    static let card = Color("CardBackground")
    static let border = Color("CardBorder")
    static let mint = Color("MintAccent")
    static let muted = Color("SecondaryText")

    static func batteryColor(_ level: Float) -> Color {
        level <= 0.2 ? .red : (level <= 0.4 ? .orange : mint)
    }
}

extension View {
    func appCard() -> some View {
        background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(AppTheme.card))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(AppTheme.border, lineWidth: 0.5))
    }
}

struct ControllerIllustration: View {
    var body: some View {
        Image("ControllerHero")
            .resizable()
            .scaledToFit()
            .accessibilityHidden(true)
    }
}

struct ConnectionBadge: View {
    let connected: Bool

    var body: some View {
        HStack(spacing: 7) {
            Circle().frame(width: 6, height: 6).accessibilityHidden(true)
            Text(connected ? "Connected".localized : "Connection Pending".localized)
                .fixedSize(horizontal: false, vertical: true)
        }
            .font(.caption.weight(.semibold))
            .foregroundColor(connected ? Color.accentColor : AppTheme.muted)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Capsule().fill(connected ? AppTheme.mint.opacity(0.15) : AppTheme.border.opacity(0.5)))
    }
}
