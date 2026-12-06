import SwiftUI

/// 떨어진 네 개의 오각형 방향키. 크기는 바깥 frame(정사각형)을 따른다.
struct DPadView: View {
    let xValue: Float
    let yValue: Float
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let u = proxy.size.width / 100
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height / 2)
            ZStack {
                cap(active: yValue > 0.3, unit: u).position(x: center.x, y: center.y - 30 * u)
                cap(active: yValue < -0.3, unit: u).rotationEffect(.degrees(180)).position(x: center.x, y: center.y + 30 * u)
                cap(active: xValue < -0.3, unit: u).rotationEffect(.degrees(-90)).position(x: center.x - 30 * u, y: center.y)
                cap(active: xValue > 0.3, unit: u).rotationEffect(.degrees(90)).position(x: center.x + 30 * u, y: center.y)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("D-pad")
        .accessibilityValue("X \(xValue), Y \(yValue)")
    }

    /// 위쪽 키 기준으로 그리고, 나머지는 돌려서 쓴다.
    private func cap(active: Bool, unit u: CGFloat) -> some View {
        let palette = TesterPalette(scheme: scheme)
        return ZStack {
            if active {
                DPadCap().fill(AppTheme.mint)
                    .shadow(color: AppTheme.mint.opacity(0.45), radius: 6 * u)
            } else {
                DPadCap().fill(palette.keyFill)
                    .shadow(color: palette.shadow, radius: 2.5 * u, y: 1.5 * u)
                DPadCap().stroke(palette.keyStroke, lineWidth: max(1, 1.3 * u))
            }
            Image(systemName: "arrowtriangle.up.fill")
                .font(.system(size: 10 * u, weight: .semibold))
                .foregroundColor(active ? TesterPalette.onMint : palette.keyGlyph)
                .offset(y: -5 * u)
        }
        .frame(width: 33 * u, height: 40 * u)
        .scaleEffect(active ? 1.04 : 1)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: active)
    }
}

/// 위가 둥근 사각형이고 아래(가운데 쪽)가 둥근 꼭짓점으로 모인다.
private struct DPadCap: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let r = w * 0.26
        let shoulder = h * 0.6
        let tip = CGPoint(x: rect.midX, y: rect.maxY)
        return Path { p in
            p.move(to: CGPoint(x: r, y: 0))
            p.addLine(to: CGPoint(x: w - r, y: 0))
            p.addQuadCurve(to: CGPoint(x: w, y: r), control: CGPoint(x: w, y: 0))
            p.addLine(to: CGPoint(x: w, y: shoulder))
            p.addQuadCurve(to: CGPoint(x: w - w * 0.1, y: shoulder + h * 0.1), control: CGPoint(x: w, y: shoulder + h * 0.05))
            p.addLine(to: CGPoint(x: tip.x + w * 0.1, y: tip.y - h * 0.04))
            p.addQuadCurve(to: CGPoint(x: tip.x - w * 0.1, y: tip.y - h * 0.04), control: tip)
            p.addLine(to: CGPoint(x: w * 0.1, y: shoulder + h * 0.1))
            p.addQuadCurve(to: CGPoint(x: 0, y: shoulder), control: CGPoint(x: 0, y: shoulder + h * 0.05))
            p.addLine(to: CGPoint(x: 0, y: r))
            p.addQuadCurve(to: CGPoint(x: r, y: 0), control: .zero)
            p.closeSubpath()
        }
    }
}
