import SwiftUI

/// 다이어그램 버튼. 크기는 바깥 frame을 따른다. 어깨 버튼은 둥근 사각형, 나머지는 원·캡슐로 그린다.
struct ControllerButton: View {
    enum Glyph {
        case symbol(String)
        case text(String)
    }

    let glyph: Glyph
    /// VoiceOver 이름
    let label: String
    var isShoulder = false
    /// 버튼 높이 대비 기호 크기
    var glyphScale: CGFloat = 0.42
    var isPressed = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let h = proxy.size.height
            let palette = TesterPalette(scheme: scheme)
            let shape = RoundedRectangle(cornerRadius: isShoulder ? h * 0.4 : h / 2, style: .continuous)
            ZStack {
                if isPressed {
                    shape.fill(AppTheme.mint)
                        .shadow(color: AppTheme.mint.opacity(0.45), radius: h * 0.18)
                } else {
                    shape.fill(palette.roundFill)
                        .shadow(color: palette.shadow, radius: h * 0.06, y: h * 0.04)
                    shape.inset(by: h * 0.09).stroke(palette.highlight, lineWidth: 1)
                    shape.stroke(palette.roundRing, lineWidth: max(1, h * (isShoulder ? 0.035 : 0.06)))
                }
                switch glyph {
                case .symbol(let name):
                    Image(systemName: name).font(.system(size: h * glyphScale, weight: .medium))
                case .text(let text):
                    Text(text).font(.system(size: h * glyphScale, weight: .semibold, design: isShoulder ? .default : .rounded))
                }
            }
            .foregroundColor(isPressed ? TesterPalette.onMint : .primary)
        }
        .scaleEffect(isPressed ? 1.04 : 1)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: isPressed)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(isPressed ? "1" : "0")
    }
}
