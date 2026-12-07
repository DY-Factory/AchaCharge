//
//  LiveActivityPreviewCard.swift
//  Controllers
//
//  페이월에서 잠금화면 Live Activity와 Dynamic Island 동작 모습을 한눈에 보여 주는 시각 미리보기.
//  순수 SwiftUI 컴포넌트라 iOS 15+에서도 동일하게 렌더링되며 Light/Dark와 9개 언어에 대응한다.
//

import SwiftUI

struct LiveActivityPreviewCard: View {
    var body: some View {
        VStack(spacing: 14) {
            // Dynamic Island 알약 미리보기
            VStack(spacing: 6) {
                HStack(spacing: 14) {
                    Image(systemName: "gamecontroller.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                    Spacer(minLength: 16)
                    HStack(spacing: 4) {
                        Image(systemName: "battery.75")
                            .font(.caption.weight(.semibold))
                        Text("72%")
                            .font(.subheadline.weight(.bold))
                            .monospacedDigit()
                    }
                    .foregroundColor(AppTheme.mint)
                }
                .padding(.horizontal, 16)
                .frame(height: 36)
                .frame(maxWidth: 210)
                .background(Color(red: 0.05, green: 0.07, blue: 0.09), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))

                Text("Dynamic Island".localized)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(AppTheme.muted)
            }

            // 잠금화면 Live Activity 카드 미리보기
            VStack(spacing: 6) {
                HStack(spacing: 14) {
                    Image(systemName: "gamecontroller.fill")
                        .font(.title3)
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                        .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))

                    VStack(alignment: .leading, spacing: 6) {
                        Text("DualSense Wireless Controller")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.18))
                            PreviewProgressBarShape(progress: 0.72)
                                .fill(AppTheme.mint)
                        }
                        .frame(height: 6)
                    }

                    HStack(spacing: 4) {
                        Image(systemName: "battery.75")
                            .font(.subheadline)
                        Text("72%")
                            .font(.subheadline.weight(.bold))
                            .monospacedDigit()
                    }
                    .foregroundColor(AppTheme.mint)
                    .fixedSize()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color(red: 0.11, green: 0.15, blue: 0.20), in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.12), lineWidth: 1))

                Text("Lock Screen".localized)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(AppTheme.muted)
            }

            // 저전력 충전 알림 배지
            HStack(spacing: 8) {
                Image(systemName: "bell.badge.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.accentColor)
                Text("Charge Alert Preview %@".localized(with: ["20%"]))
                    .font(.caption.weight(.medium))
                    .foregroundColor(.primary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(AppTheme.mint.opacity(0.14), in: Capsule())
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.border, lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("paywall.liveActivityPreview")
    }
}

private struct PreviewProgressBarShape: Shape {
    let progress: CGFloat

    func path(in rect: CGRect) -> Path {
        let clamped = max(0, min(1, progress))
        let fillRect = CGRect(x: rect.minX, y: rect.minY, width: rect.width * clamped, height: rect.height)
        return Path(roundedRect: fillRect, cornerRadius: rect.height / 2)
    }
}
