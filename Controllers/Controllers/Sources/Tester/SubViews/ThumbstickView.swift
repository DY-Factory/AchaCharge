import SwiftUI

/// 밝은 링 하우징 안의 어두운 스틱. 크기는 바깥 frame(정사각형)을 따른다. 스틱을 누르면(L3/R3) 테두리가 민트로 빛난다.
struct ThumbstickView: View {
    let direction: Direction
    let xValue: Float
    let yValue: Float
    var isPressed = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let d = proxy.size.width
            let disc = d * 0.75
            let dark = scheme == .dark
            ZStack {
                // 하우징
                Circle().fill(LinearGradient(colors: dark
                                             ? [AppTheme.border.opacity(0.9), AppTheme.background.opacity(0.9)]
                                             : [AppTheme.border.opacity(0.55), AppTheme.muted.opacity(0.38)],
                                             startPoint: .top, endPoint: .bottom))
                    .shadow(color: Color.black.opacity(dark ? 0.35 : 0.1), radius: d * 0.04, y: d * 0.02)
                Circle().stroke(AppTheme.muted.opacity(dark ? 0.35 : 0.3), lineWidth: 1)
                // 스틱
                ZStack {
                    Circle().fill(LinearGradient(colors: [Color(red: 0.24, green: 0.28, blue: 0.32), Color(red: 0.12, green: 0.15, blue: 0.18)],
                                                 startPoint: .top, endPoint: .bottom))
                    if isPressed {
                        Circle().stroke(AppTheme.mint, lineWidth: max(2, d * 0.035))
                            .shadow(color: AppTheme.mint.opacity(0.6), radius: d * 0.06)
                    } else {
                        Circle().stroke(dark ? Color.white.opacity(0.7) : Color.black.opacity(0.25), lineWidth: dark ? 1.4 : 1)
                    }
                }
                .frame(width: disc, height: disc)
                .scaleEffect(isPressed ? 0.93 : 1)
                Path { p in
                    p.move(to: CGPoint(x: d / 2, y: (d - disc) / 2 + 3)); p.addLine(to: CGPoint(x: d / 2, y: (d + disc) / 2 - 3))
                    p.move(to: CGPoint(x: (d - disc) / 2 + 3, y: d / 2)); p.addLine(to: CGPoint(x: (d + disc) / 2 - 3, y: d / 2))
                }.stroke(Color.white.opacity(0.14), lineWidth: 1)
                Circle().fill(Color.white.opacity(0.16)).frame(width: d * 0.24, height: d * 0.24)
                Circle().fill(AppTheme.mint)
                    .frame(width: d * 0.25, height: d * 0.25)
                    .shadow(color: AppTheme.mint.opacity(0.5), radius: d * 0.05)
                    .offset(x: CGFloat(xValue) * d * 0.23, y: -CGFloat(yValue) * d * 0.23)
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: isPressed)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(direction == .left ? "L" : "R")
        .accessibilityIdentifier(direction == .left ? "tester.stick.left" : "tester.stick.right")
        .accessibilityValue("X \(xValue), Y \(yValue)" + (isPressed ? (direction == .left ? ", L3" : ", R3") : ""))
    }
}
