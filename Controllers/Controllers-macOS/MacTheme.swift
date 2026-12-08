import SwiftUI

enum AppTheme {
    static let background = Color(red: 0x15 / 255.0, green: 0x1A / 255.0, blue: 0x21 / 255.0)
    static let card = Color(red: 0x20 / 255.0, green: 0x28 / 255.0, blue: 0x32 / 255.0)
    static let border = Color(red: 0x30 / 255.0, green: 0x3B / 255.0, blue: 0x45 / 255.0)
    static let mint = Color(red: 0x59 / 255.0, green: 0xDD / 255.0, blue: 0xB5 / 255.0)
    static let muted = Color(red: 0xB0 / 255.0, green: 0xBE / 255.0, blue: 0xC4 / 255.0)

    static func batteryColor(_ level: Float) -> Color {
        level <= 0.2 ? .red : (level <= 0.4 ? .orange : mint)
    }
}

extension View {
    func appCard() -> some View {
        background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(AppTheme.card))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(AppTheme.border, lineWidth: 0.7))
    }

    func testerFrame(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, scale: CGFloat) -> some View {
        frame(width: width * scale, height: height * scale)
            .position(x: x * scale, y: y * scale)
    }
}

enum TesterLayout {
    static let width: CGFloat = 660
    static let controlsWidth: CGFloat = 560
    static let controlsTop: CGFloat = 8
    static let controlsBottom: CGFloat = 239
    static let hintY: CGFloat = 262
}

struct TesterPalette {
    let scheme: ColorScheme

    var outline: Color { AppTheme.muted.opacity(0.36) }
    var bodyFill: LinearGradient {
        LinearGradient(colors: [AppTheme.border.opacity(0.4), AppTheme.border.opacity(0)],
                       startPoint: .top, endPoint: .bottom)
    }
    var keyFill: LinearGradient {
        LinearGradient(colors: [AppTheme.muted.opacity(0.66), AppTheme.muted.opacity(0.5)],
                       startPoint: .top, endPoint: .bottom)
    }
    var keyStroke: Color { Color.white.opacity(0.22) }
    var keyGlyph: Color { AppTheme.card }
    var roundFill: LinearGradient {
        LinearGradient(colors: [AppTheme.border.opacity(0.7), AppTheme.card],
                       startPoint: .top, endPoint: .bottom)
    }
    var roundRing: Color { AppTheme.muted.opacity(0.55) }
    var highlight: Color { Color.white.opacity(0.06) }
    var shadow: Color { Color.black.opacity(0.3) }
    static let onMint = Color(red: 0.04, green: 0.22, blue: 0.18)
}
