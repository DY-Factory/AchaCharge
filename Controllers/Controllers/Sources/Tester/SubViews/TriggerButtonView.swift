import SwiftUI

/// 트리거 이름 · 캡슐 게이지 · 값. 시안 좌표 190 × 20을 scale 배로 그린다(값 칸은 "100%"가 들어가는 폭).
struct TriggerButtonView: View {
    let label: String
    let value: Float
    let scale: CGFloat

    var body: some View {
        let s = scale
        let fraction = CGFloat(min(max(value, 0), 1))
        HStack(spacing: 0) {
            Text(label).font(.system(size: 14.5 * s, weight: .bold))
                .frame(width: 30 * s, alignment: .leading)
            ZStack(alignment: .leading) {
                Capsule().fill(AppTheme.border.opacity(0.55))
                if fraction > 0 {
                    Capsule().fill(AppTheme.mint).frame(width: max(14 * s, 108 * s * fraction))
                }
                Capsule().stroke(AppTheme.muted.opacity(0.35), lineWidth: 1)
            }
            .frame(width: 108 * s, height: 14 * s)
            Text("\(Int(value * 100))%").font(.system(size: 14.5 * s, weight: .semibold).monospacedDigit())
                .padding(.leading, 8 * s)
                .frame(width: 52 * s, alignment: .leading)
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }
}
