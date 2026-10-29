import SwiftUI

/// 다이어그램 버튼. 크기는 바깥 frame을 따른다. 정사각형이면 원, 아니면 캡슐(어깨 버튼은 둥근 사각형)로 그린다.
struct ControllerButton: View {
    let systemName: String
    var isPressed = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var shoulderLabel: String? {
        if systemName.hasPrefix("l1.") { return "L1" }
        if systemName.hasPrefix("r1.") { return "R1" }
        return nil
    }
    private var symbol: String {
        switch systemName {
        case "triangle.circle": return "triangle"
        case "square.circle": return "square"
        case "circle.circle": return "circle"
        case "x.circle": return "xmark"
        default: return systemName
        }
    }
    private var buttonLabel: String {
        switch systemName {
        case "triangle.circle": return "△"
        case "square.circle": return "□"
        case "circle.circle": return "○"
        case "x.circle": return "×"
        case "minus": return "Create"
        case "line.horizontal.3": return "Options"
        case "playstation.logo": return "PS"
        default: return shoulderLabel ?? systemName
        }
    }
    /// 버튼 높이 대비 기호 크기
    private var glyphRatio: CGFloat {
        switch systemName {
        case "minus", "line.horizontal.3": return 0.5
        case "playstation.logo": return 0.5
        case "x.circle": return 0.46
        default: return 0.42
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let h = proxy.size.height
            let palette = TesterPalette(scheme: scheme)
            let shape = RoundedRectangle(cornerRadius: shoulderLabel == nil ? h / 2 : h * 0.4, style: .continuous)
            ZStack {
                if isPressed {
                    shape.fill(AppTheme.mint)
                        .shadow(color: AppTheme.mint.opacity(0.45), radius: h * 0.18)
                } else {
                    shape.fill(palette.roundFill)
                        .shadow(color: palette.shadow, radius: h * 0.06, y: h * 0.04)
                    shape.inset(by: h * 0.09).stroke(palette.highlight, lineWidth: 1)
                    shape.stroke(palette.roundRing, lineWidth: max(1, h * (shoulderLabel == nil ? 0.06 : 0.035)))
                }
                if let label = shoulderLabel {
                    Text(label).font(.system(size: h * 0.46, weight: .semibold))
                } else {
                    Image(systemName: symbol).font(.system(size: h * glyphRatio, weight: .medium))
                }
            }
            .foregroundColor(isPressed ? TesterPalette.onMint : .primary)
        }
        .scaleEffect(isPressed ? 1.04 : 1)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: isPressed)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(buttonLabel)
        .accessibilityValue(isPressed ? "1" : "0")
    }
}
