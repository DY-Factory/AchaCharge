import SwiftUI
import AppKit

struct MacTesterOverlayView: View {
    @ObservedObject var overlay: MacOverlayManager
    @ObservedObject var model: MacTesterModel

    @State private var isEditingOpacity: Bool = false

    private var showControlBar: Bool {
        !overlay.isClickThrough && (overlay.isHoveringPanel || isEditingOpacity)
    }

    private var clampedOpacity: Double {
        max(0.0, min(1.0, overlay.backgroundOpacity))
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)

        ZStack {
            // 배경 레이어: 0% 완전 투명 ~ 50% 반투명 글래스 ~ 100% 불투명 Charcoal
            overlayBackground(shape: shape)

            // 컨트롤러 다이어그램: 패널을 꽉 채우도록 중앙 배치
            GeometryReader { proxy in
                let size = proxy.size
                let padX: CGFloat = max(10, size.width * 0.03)
                let padTop: CGFloat = max(10, size.height * 0.05)
                let padBottom: CGFloat = max(10, size.height * 0.05)
                let area = CGRect(
                    x: padX,
                    y: padTop,
                    width: max(size.width - padX * 2, 160),
                    height: max(size.height - padTop - padBottom, 110)
                )
                let contentBottom: CGFloat = 276
                let span = contentBottom - TesterLayout.controlsTop
                let scale = max(min(area.width / TesterLayout.controlsWidth, area.height / span, 1.35), 0.30)
                let origin = CGPoint(
                    x: area.midX - TesterLayout.width / 2 * scale,
                    y: area.minY + (area.height - span * scale) / 2 - TesterLayout.controlsTop * scale
                )
                let extent = min((size.height - origin.y) / scale, contentBottom + 12)

                MacControllerDiagramView(model: model, scale: scale, extent: extent)
                    .frame(width: TesterLayout.width * scale, height: extent * scale, alignment: .topLeading)
                    .offset(x: origin.x, y: origin.y)
                    .opacity(model.isConnected ? 1.0 : 0.55)
                    .shadow(
                        color: clampedOpacity < 0.25 ? Color.black.opacity(0.45) : .clear,
                        radius: clampedOpacity < 0.25 ? 2.5 : 0,
                        y: clampedOpacity < 0.25 ? 1 : 0
                    )
            }

            // 컨트롤러 미연결 시 하단 중앙 미니 상태 배지
            if !model.isConnected {
                VStack {
                    Spacer()
                    HStack(spacing: 5) {
                        Circle()
                            .fill(AppTheme.muted)
                            .frame(width: 5, height: 5)
                        Text(MacCopy.isKorean ? "컨트롤러 연결 대기" : "Waiting for controller")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(AppTheme.background.opacity(0.78), in: Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 0.7))
                    .padding(.bottom, 10)
                }
                .allowsHitTesting(false)
            }

            // 호버 시에만 노출되는 미니 컨트롤 바
            VStack {
                if showControlBar {
                    hoverControlBar
                        .padding(.top, 8)
                        .padding(.horizontal, 10)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
                Spacer()
            }
            .animation(.easeOut(duration: 0.16), value: showControlBar)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(shape)
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func overlayBackground(shape: RoundedRectangle) -> some View {
        ZStack {
            // 클릭 투과 OFF일 때 0% 완전 투명 상태에서도 드래그·호버 히트테스트가 안정적으로 동작하도록 최소 알파 레이어 배치
            if !overlay.isClickThrough {
                shape.fill(Color.black.opacity(0.004))
            }

            // 반투명 구간 macOS HUD 글래스 블러
            MacOverlayGlassView(opacity: clampedOpacity)
                .clipShape(shape)

            // Charcoal 배경 틴트 (0% -> 투명, 50% -> 반투명, 100% -> 불투명 Charcoal)
            if clampedOpacity > 0.005 {
                shape.fill(AppTheme.background.opacity(clampedOpacity))
                shape.stroke(
                    AppTheme.border.opacity(min(0.85, clampedOpacity * 1.1)),
                    lineWidth: 1
                )
            } else if showControlBar {
                // 0% 투명 상태에서 호버 중일 때만 드래그 영역을 은은하게 안내
                shape.stroke(AppTheme.mint.opacity(0.32), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
            }
        }
    }

    private var hoverControlBar: some View {
        HStack(spacing: 6) {
            Image(systemName: "circle.lefthalf.filled")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(AppTheme.mint)

            Slider(
                value: $overlay.backgroundOpacity,
                in: 0.0...1.0,
                onEditingChanged: { editing in
                    isEditingOpacity = editing
                }
            )
            .controlSize(.mini)
            .tint(AppTheme.mint)
            .frame(minWidth: 68, maxWidth: 110)

            Text("\(overlay.opacityPercent)%")
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundColor(.white.opacity(0.9))
                .frame(width: 30, alignment: .trailing)

            Divider()
                .frame(height: 12)
                .overlay(Color.white.opacity(0.16))

            HStack(spacing: 3) {
                ForEach(MacOverlaySizePreset.allCases) { preset in
                    let selected = overlay.sizePreset == preset
                    Button {
                        overlay.sizePreset = preset
                    } label: {
                        Text(preset.shortLabel)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(selected ? TesterPalette.onMint : AppTheme.muted)
                            .frame(width: 20, height: 18)
                            .background(
                                selected ? AppTheme.mint : Color.white.opacity(0.08),
                                in: RoundedRectangle(cornerRadius: 5, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider()
                .frame(height: 12)
                .overlay(Color.white.opacity(0.16))

            Button {
                overlay.isClickThrough = true
            } label: {
                Image(systemName: "lock.open")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.9))
                    .frame(width: 22, height: 20)
                    .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            }
            .buttonStyle(.plain)
            .help(MacCopy.isKorean
                  ? "클릭 투과 켜기 (메뉴 막대에서 언제든 해제 가능)"
                  : "Enable Click-through (unlock anytime from menu bar)")

            Button {
                overlay.hide()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.85))
                    .frame(width: 22, height: 20)
                    .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            }
            .buttonStyle(.plain)
            .help(MacCopy.isKorean ? "오버레이 닫기" : "Close Overlay")
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(AppTheme.background.opacity(0.92), in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 0.8))
    }
}

private struct MacOverlayGlassView: NSViewRepresentable {
    let opacity: Double

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        view.appearance = NSAppearance(named: .darkAqua)
        view.wantsLayer = true
        view.layer?.cornerRadius = 20
        view.layer?.masksToBounds = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        let clamped = max(0.0, min(1.0, opacity))
        if clamped <= 0.005 || clamped >= 0.995 {
            nsView.isHidden = true
            nsView.alphaValue = 0
        } else {
            nsView.isHidden = false
            let fadeIn = min(1.0, clamped / 0.25)
            let fadeOut = clamped > 0.80 ? max(0.0, (1.0 - clamped) / 0.20) : 1.0
            nsView.alphaValue = CGFloat(fadeIn * fadeOut)
        }
    }
}
