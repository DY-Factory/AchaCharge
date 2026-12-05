import SwiftUI
import ControllerKit

struct TesterView: View {
    @StateObject private var model = TesterModel()
    @Environment(\.sizeCategory) private var sizeCategory

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                panel.frame(height: max(proxy.size.height - 16, sizeCategory.isAccessibilityCategory ? 650 : 245))
                    .padding(8)
            }
        }
        .background(AppTheme.background.ignoresSafeArea())
        .lockedOrientation(.landscape)
        .onAppear { model.setupController() }
        .onDisappear { model.finishTesting() }
    }

    private var panel: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let side = min(max(size.width * 0.2, 140), 180)
            // 다이어그램은 왼쪽 연결 카드와 위쪽 제목·배터리 줄을 피한 영역 가운데에 놓는다.
            let area = CGRect(x: 16 + side + 24, y: 48, width: size.width - side - 16 - 24 - 28, height: size.height - 48 - 12)
            let span = TesterLayout.hintY + 10 - TesterLayout.controlsTop
            let scale = max(min(area.width / TesterLayout.controlsWidth, area.height / span, 1.5), 0.3)
            let origin = CGPoint(x: area.midX - TesterLayout.width / 2 * scale,
                                 y: area.minY + (area.height - span * scale) / 2 - TesterLayout.controlsTop * scale)
            // 몸체는 힌트 아래에서 흐려져 아래 가운데 선(y 290) 전에 사라진다. 카드가 낮으면 카드 끝에서 잘린다.
            let extent = min((size.height - origin.y) / scale, TesterLayout.hintY + 22)
            ZStack(alignment: .topLeading) {
                diagram(scale: scale, extent: extent)
                    .frame(width: TesterLayout.width * scale, height: extent * scale, alignment: .topLeading)
                    .offset(x: origin.x, y: origin.y)
                VStack(alignment: .leading, spacing: 12) {
                    Text("Tester".localized).font(.title2.bold())
                    deviceCard.frame(width: side, alignment: .leading)
                }
                .padding(.leading, 16).padding(.top, 14)
                if model.isConnected && model.hasBatteryInfo {
                    HStack(spacing: 7) {
                        BatteryGlyph(level: model.batteryLevel)
                        Text("\(Int(model.batteryLevel * 100))%").monospacedDigit()
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .trailing).padding(.trailing, 18).padding(.top, 20)
                }
                HStack(spacing: 7) {
                    Circle().fill(AppTheme.mint).frame(width: 7, height: 7)
                    Text("Tester Hint".localized).font(.footnote).foregroundColor(AppTheme.muted)
                }
                .fixedSize()
                .position(x: area.midX, y: origin.y + TesterLayout.hintY * scale)
            }
        }
        .appCard()
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var deviceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(model.isConnected ? model.vendorName : "Controller not connected".localized)
                .font(.headline).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 7) {
                Circle().fill(model.isConnected ? AppTheme.mint : AppTheme.muted).frame(width: 8, height: 8)
                Text((model.isConnected ? "Connected" : "Connection Pending").localized)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(model.isConnected ? .accentColor : AppTheme.muted)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.border.opacity(0.35), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    /// 좌표는 시안을 옮긴 660pt 폭 기준이다. `extent`는 다이어그램 위쪽부터 카드 아래까지의 높이(시안 좌표).
    private func diagram(scale s: CGFloat, extent: CGFloat) -> some View {
        let xbox = model.layout == .xbox
        return ZStack(alignment: .topLeading) {
            TesterBody(layout: model.layout, extent: extent)
                .frame(width: TesterLayout.width * s, height: extent * s)
            TriggerButtonView(label: xbox ? "LT" : "L2", value: model.triggerL2, scale: s)
                .testerFrame(x: 160, y: 18, width: 190, height: 20, scale: s)
            TriggerButtonView(label: xbox ? "RT" : "R2", value: model.triggerR2, scale: s)
                .testerFrame(x: 508, y: 18, width: 190, height: 20, scale: s)
            ControllerButton(glyph: .text(xbox ? "LB" : "L1"), label: xbox ? "LB" : "L1",
                             isShoulder: true, glyphScale: 0.46, isPressed: model.buttonL1)
                .testerFrame(x: xbox ? 190 : 170, y: 50, width: 100, height: 30, scale: s)
            ControllerButton(glyph: .text(xbox ? "RB" : "R1"), label: xbox ? "RB" : "R1",
                             isShoulder: true, glyphScale: 0.46, isPressed: model.buttonR1)
                .testerFrame(x: xbox ? 470 : 490, y: 50, width: 100, height: 30, scale: s)
            if xbox {
                xboxControls(scale: s)
            } else {
                playStationControls(scale: s)
            }
        }
    }

    /// DualSense: 위쪽 가운데 큰 터치패드, 양옆에 방향키·버튼, 아래 가운데에 두 스틱과 PS 버튼
    @ViewBuilder private func playStationControls(scale s: CGFloat) -> some View {
        TouchpadView(primary: model.touchPrimary, secondary: model.touchSecondary, isPressed: model.touchpadPressed)
            .testerFrame(x: 330, y: 105, width: 216, height: 88, scale: s)
        DPadView(xValue: model.dpadX, yValue: model.dpadY)
            .testerFrame(x: 158, y: 132, width: 96, height: 96, scale: s)
        ControllerButton(glyph: .symbol("minus"), label: "Create", glyphScale: 0.5, isPressed: model.buttonOptions)
            .testerFrame(x: 202, y: 82, width: 26, height: 20, scale: s)
        ControllerButton(glyph: .symbol("line.horizontal.3"), label: "Options", glyphScale: 0.5, isPressed: model.buttonMenu)
            .testerFrame(x: 458, y: 82, width: 26, height: 20, scale: s)
        ControllerButton(glyph: .symbol("playstation.logo"), label: "PS", glyphScale: 0.5, isPressed: model.buttonHome)
            .testerFrame(x: 330, y: 208, width: 36, height: 36, scale: s)
        ThumbstickView(direction: .left, xValue: model.leftStickX, yValue: model.leftStickY, isPressed: model.buttonL3)
            .testerFrame(x: 240, y: 197, width: 83, height: 83, scale: s)
        ThumbstickView(direction: .right, xValue: model.rightStickX, yValue: model.rightStickY, isPressed: model.buttonR3)
            .testerFrame(x: 420, y: 197, width: 83, height: 83, scale: s)
        ControllerButton(glyph: .symbol("triangle"), label: "△", isPressed: model.buttonY)
            .testerFrame(x: 502, y: 96, width: 36, height: 36, scale: s)
        ControllerButton(glyph: .symbol("square"), label: "□", isPressed: model.buttonX)
            .testerFrame(x: 466, y: 132, width: 36, height: 36, scale: s)
        ControllerButton(glyph: .symbol("circle"), label: "○", isPressed: model.buttonB)
            .testerFrame(x: 538, y: 132, width: 36, height: 36, scale: s)
        ControllerButton(glyph: .symbol("xmark"), label: "×", glyphScale: 0.46, isPressed: model.buttonA)
            .testerFrame(x: 502, y: 168, width: 36, height: 36, scale: s)
    }

    /// Xbox: 왼쪽 스틱이 위, 방향키와 오른쪽 스틱이 아래에 있는 비대칭 배치
    @ViewBuilder private func xboxControls(scale s: CGFloat) -> some View {
        ThumbstickView(direction: .left, xValue: model.leftStickX, yValue: model.leftStickY, isPressed: model.buttonL3)
            .testerFrame(x: 186, y: 124, width: 76, height: 76, scale: s)
        DPadWell()
            .testerFrame(x: 253, y: 204, width: 90, height: 90, scale: s)
        DPadView(xValue: model.dpadX, yValue: model.dpadY)
            .testerFrame(x: 253, y: 204, width: 84, height: 84, scale: s)
        ControllerButton(glyph: .symbol("xbox.logo"), label: "Xbox", glyphScale: 0.52, isPressed: model.buttonHome)
            .testerFrame(x: 330, y: 82, width: 40, height: 40, scale: s)
        ControllerButton(glyph: .symbol("rectangle.on.rectangle"), label: "View", glyphScale: 0.5, isPressed: model.buttonOptions)
            .testerFrame(x: 291, y: 124, width: 26, height: 20, scale: s)
        ControllerButton(glyph: .symbol("line.horizontal.3"), label: "Menu", glyphScale: 0.5, isPressed: model.buttonMenu)
            .testerFrame(x: 369, y: 124, width: 26, height: 20, scale: s)
        ThumbstickView(direction: .right, xValue: model.rightStickX, yValue: model.rightStickY, isPressed: model.buttonR3)
            .testerFrame(x: 403, y: 192, width: 76, height: 76, scale: s)
        ControllerButton(glyph: .text("Y"), label: "Y", glyphScale: 0.5, isPressed: model.buttonY)
            .testerFrame(x: 469, y: 92, width: 34, height: 34, scale: s)
        ControllerButton(glyph: .text("X"), label: "X", glyphScale: 0.5, isPressed: model.buttonX)
            .testerFrame(x: 433, y: 128, width: 34, height: 34, scale: s)
        ControllerButton(glyph: .text("B"), label: "B", glyphScale: 0.5, isPressed: model.buttonB)
            .testerFrame(x: 505, y: 128, width: 34, height: 34, scale: s)
        ControllerButton(glyph: .text("A"), label: "A", glyphScale: 0.5, isPressed: model.buttonA)
            .testerFrame(x: 469, y: 164, width: 34, height: 34, scale: s)
    }
}

/// 테스터 다이어그램 좌표계. 컨트롤러 몸체가 x 50...610, 위쪽 끝이 y 50에 오는 660pt 폭.
enum TesterLayout {
    static let width: CGFloat = 660
    /// 몸체 폭(50...610). 트리거 막대와 범퍼도 이 안에 있다.
    static let controlsWidth: CGFloat = 560
    /// 트리거 줄 위(8)부터 스틱 아래(239)까지
    static let controlsTop: CGFloat = 8
    static let controlsBottom: CGFloat = 239
    /// 안내 문구 중심. 몸체 아래 가운데(DualSense 290, Xbox 300) 위쪽에 놓인다.
    static let hintY: CGFloat = 262
}

/// 다이어그램 부품이 같이 쓰는 색. 라이트/다크는 AppTheme 토큰에서 만든다.
struct TesterPalette {
    let scheme: ColorScheme

    var outline: Color { AppTheme.muted.opacity(scheme == .dark ? 0.36 : 0.3) }
    /// 위쪽만 살짝 밝히고 아래로 갈수록 카드와 같아져서 면의 경계가 보이지 않는다.
    var bodyFill: LinearGradient {
        LinearGradient(colors: [AppTheme.border.opacity(scheme == .dark ? 0.4 : 0.3), AppTheme.border.opacity(0)],
                       startPoint: .top, endPoint: .bottom)
    }
    /// 방향키 바탕. 다크에서는 시안처럼 밝은 회색 캡으로 보인다.
    var keyFill: LinearGradient {
        scheme == .dark
            ? LinearGradient(colors: [AppTheme.muted.opacity(0.66), AppTheme.muted.opacity(0.5)], startPoint: .top, endPoint: .bottom)
            : LinearGradient(colors: [AppTheme.card, AppTheme.border.opacity(0.95)], startPoint: .top, endPoint: .bottom)
    }
    var keyStroke: Color { scheme == .dark ? Color.white.opacity(0.22) : AppTheme.muted.opacity(0.5) }
    var keyGlyph: Color { scheme == .dark ? AppTheme.card : Color.primary.opacity(0.85) }
    /// 원형·캡슐 버튼 바탕
    var roundFill: LinearGradient {
        scheme == .dark
            ? LinearGradient(colors: [AppTheme.border.opacity(0.7), AppTheme.card], startPoint: .top, endPoint: .bottom)
            : LinearGradient(colors: [AppTheme.card, AppTheme.border.opacity(0.6)], startPoint: .top, endPoint: .bottom)
    }
    var roundRing: Color { AppTheme.muted.opacity(scheme == .dark ? 0.55 : 0.42) }
    var highlight: Color { Color.white.opacity(scheme == .dark ? 0.06 : 0.9) }
    var shadow: Color { Color.black.opacity(scheme == .dark ? 0.3 : 0.08) }
    /// 민트 위의 글자는 짙은 녹색
    static let onMint = Color(red: 0.04, green: 0.22, blue: 0.18)
}

extension View {
    /// 시안 좌표의 중심(x, y)과 크기를 scale 배로 옮긴다. scaleEffect와 달리 확대해도 선과 글자가 흐려지지 않는다.
    func testerFrame(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, scale: CGFloat) -> some View {
        frame(width: width * scale, height: height * scale)
            .position(x: x * scale, y: y * scale)
    }
}

/// 컨트롤러 몸체. 위쪽은 또렷하게, 그립은 카드 아래로 이어지며 흐려진다.
private struct TesterBody: View {
    let layout: ControllerLayout
    let extent: CGFloat
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = TesterPalette(scheme: scheme)
        let fadeStart = max(min((TesterLayout.controlsBottom + 10) / extent, 0.95), 0)
        let shell = TesterShell(layout: layout)
        ZStack {
            shell.fill(palette.bodyFill)
            shell.stroke(palette.outline, style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
        }
        .mask(LinearGradient(stops: [.init(color: .black, location: fadeStart), .init(color: .clear, location: 1)],
                             startPoint: .top, endPoint: .bottom))
        .accessibilityHidden(true)
    }
}

/// 실제 컨트롤러 정면 사진에서 뽑은 실루엣(윤곽선을 1.2pt 오차로 줄인 점). 사진: Wikimedia Commons
/// "Playstation 5 DualSense controller in Midnight Black, 2026-02-07 (front).jpg" (CC BY-SA 4.0),
/// "Xbox Series Controller Gold Shadow Special Edition.jpg" (CC BY 4.0).
/// 왼쪽 절반만 위 가운데 → 왼쪽 그립 → 아래 가운데 순서로 두고, x = 330 기준으로 뒤집어 닫는다.
private struct TesterShell: Shape {
    let layout: ControllerLayout

    func path(in rect: CGRect) -> Path {
        let half = layout == .xbox ? Self.xbox : Self.playStation
        let points = half + half.reversed().dropFirst().dropLast().map { CGPoint(x: TesterLayout.width - $0.x, y: $0.y) }
        let s = rect.width / TesterLayout.width
        return Self.smoothClosed(points).applying(CGAffineTransform(scaleX: s, y: s))
    }

    /// 점을 모두 지나는 닫힌 곡선(Catmull-Rom → 3차 베지어)
    private static func smoothClosed(_ p: [CGPoint]) -> Path {
        var path = Path()
        let n = p.count
        path.move(to: p[0])
        for i in 0..<n {
            let p0 = p[(i - 1 + n) % n], p1 = p[i], p2 = p[(i + 1) % n], p3 = p[(i + 2) % n]
            path.addCurve(to: p2,
                          control1: CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6),
                          control2: CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6))
        }
        path.closeSubpath()
        return path
    }

    private static let playStation: [CGPoint] = [
        (330, 50), (304.9, 50), (252, 52.3), (223.9, 55.2), (222, 59.8), (217.3, 61.7), (210.3, 61.7), (204.6, 56.6),
        (198.6, 54.2), (175.1, 52.8), (148.4, 57), (136.2, 61.2), (120.3, 73), (107.2, 88.9), (89.4, 125.4),
        (74.8, 167.6), (58.9, 236), (52.3, 281.5), (50, 312.9), (50, 348.5), (52.8, 379.9), (58.4, 402.9),
        (62.2, 410.4), (73, 420.2), (82.8, 425.8), (125, 442.7), (135.8, 428.2), (145.1, 408), (185.4, 292.7),
        (196.7, 286.7), (212.1, 285.2), (259.9, 289), (306.8, 289.5), (330, 289.5),
    ].map(CGPoint.init)

    private static let xbox: [CGPoint] = [
        (330, 52.2), (238.3, 53.6), (231.9, 50), (218.9, 50), (190.9, 55.8), (172.2, 64.4), (155, 79.5), (142.7, 94.6),
        (110.4, 151.4), (86.7, 203.8), (65.1, 264.9), (52.9, 314.5), (50, 335.4), (50, 366.3), (52.9, 382.1),
        (62.9, 406.6), (69.4, 415.2), (80.2, 424.5), (93.9, 431), (101.8, 432.4), (110.4, 430.3), (124.8, 420.2),
        (135.5, 410.2), (155, 385.7), (169.3, 363.4), (195.9, 314.5), (206, 305.9), (222.5, 299.4), (262, 300),
        (330, 300),
    ].map(CGPoint.init)
}

private extension CGPoint {
    init(_ xy: (CGFloat, CGFloat)) { self.init(x: xy.0, y: xy.1) }
}

/// DualSense 터치패드. 위가 넓은 사다리꼴 면에 손가락 위치(최대 2개)를 민트 점으로, 누르면 면 전체를 민트로 표시한다.
private struct TouchpadView: View {
    let primary: CGPoint?
    let secondary: CGPoint?
    let isPressed: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let palette = TesterPalette(scheme: scheme)
            let shape = TouchpadShape()
            let dot = size.width * 0.07
            ZStack(alignment: .topLeading) {
                if isPressed {
                    shape.fill(AppTheme.mint.opacity(0.28))
                    shape.stroke(AppTheme.mint, lineWidth: 1.4)
                } else {
                    shape.fill(scheme == .dark ? AppTheme.background.opacity(0.45) : AppTheme.border.opacity(0.4))
                    shape.stroke(palette.outline, lineWidth: 1.2)
                }
                ForEach(Array([primary, secondary].compactMap { $0 }.enumerated()), id: \.offset) { _, touch in
                    Circle().fill(AppTheme.mint)
                        .frame(width: dot, height: dot)
                        .shadow(color: AppTheme.mint.opacity(0.55), radius: dot * 0.35)
                        // 값은 -1...1, 위가 +. 점이 면 밖으로 나가지 않게 반지름만큼 안쪽에 둔다.
                        .position(x: dot / 2 + (size.width - dot) * (min(max(touch.x, -1), 1) + 1) / 2,
                                  y: dot / 2 + (size.height - dot) * (1 - min(max(touch.y, -1), 1)) / 2)
                }
            }
            .clipShape(shape)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Touchpad".localized)
        .accessibilityIdentifier("tester.touchpad")
        .accessibilityValue("\(isPressed ? 1 : 0), \([primary, secondary].compactMap { $0 }.count)")
    }
}

/// 위가 넓고 아래로 조금 좁아지는 둥근 사다리꼴
private struct TouchpadShape: Shape {
    func path(in rect: CGRect) -> Path {
        let inset = rect.width * 0.1
        let radius = rect.height * 0.2
        let corners = [CGPoint(x: rect.maxX, y: rect.minY), CGPoint(x: rect.maxX - inset, y: rect.maxY),
                       CGPoint(x: rect.minX + inset, y: rect.maxY), CGPoint(x: rect.minX, y: rect.minY)]
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        for i in 0..<4 {
            p.addArc(tangent1End: corners[i], tangent2End: corners[(i + 1) % 4], radius: radius)
        }
        p.closeSubpath()
        return p
    }
}

/// Xbox 방향키가 놓이는 둥근 홈
private struct DPadWell: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Circle()
            .fill(scheme == .dark ? AppTheme.background.opacity(0.55) : AppTheme.border.opacity(0.45))
            .overlay(Circle().stroke(TesterPalette(scheme: scheme).outline, lineWidth: 1))
            .accessibilityHidden(true)
    }
}

/// 배터리 외곽선 안을 잔량만큼 채운다.
private struct BatteryGlyph: View {
    let level: Float

    var body: some View {
        HStack(spacing: 1.5) {
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .stroke(Color.primary.opacity(0.8), lineWidth: 1.6)
                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                    .fill(AppTheme.batteryColor(level))
                    .frame(width: max(3, 19 * CGFloat(min(max(level, 0), 1))))
                    .padding(2.5)
            }
            .frame(width: 25, height: 13.5)
            RoundedRectangle(cornerRadius: 1, style: .continuous)
                .fill(Color.primary.opacity(0.8)).frame(width: 2.5, height: 5.5)
        }
        .accessibilityHidden(true)
    }
}

extension View {
    func lockedOrientation(_ orientation: UIInterfaceOrientationMask) -> some View {
        self.modifier(OrientationModifier(orientation: orientation))
    }
}

struct OrientationModifier: ViewModifier {
    var orientation: UIInterfaceOrientationMask

    func body(content: Content) -> some View {
        content
            .onAppear {
                lockOrientation(orientation)
            }
            .onDisappear {
                lockOrientation(.all) // 다른 화면에선 회전 허용
            }
    }

    private func lockOrientation(_ orientation: UIInterfaceOrientationMask) {
        if let delegate = UIApplication.shared.delegate as? AppDelegate {
            delegate.orientationLock = orientation
            UIViewController.attemptRotationToDeviceOrientation()
        }
    }
}
