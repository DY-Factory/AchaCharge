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
            // 그립은 힌트 아래에서 흐려진다. 카드가 낮으면 카드 끝에서 잘린다.
            let extent = min((size.height - origin.y) / scale, TesterLayout.hintY + 50)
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
                .testerFrame(x: 121, y: 21, width: 182, height: 20, scale: s)
            TriggerButtonView(label: xbox ? "RT" : "R2", value: model.triggerR2, scale: s)
                .testerFrame(x: 539, y: 21, width: 182, height: 20, scale: s)
            ControllerButton(glyph: .text(xbox ? "LB" : "L1"), label: xbox ? "LB" : "L1",
                             isShoulder: true, glyphScale: 0.46, isPressed: model.buttonL1)
                .testerFrame(x: 79.5, y: 56, width: 105, height: 32, scale: s)
            ControllerButton(glyph: .text(xbox ? "RB" : "R1"), label: xbox ? "RB" : "R1",
                             isShoulder: true, glyphScale: 0.46, isPressed: model.buttonR1)
                .testerFrame(x: 580.5, y: 56, width: 105, height: 32, scale: s)
            if xbox {
                xboxControls(scale: s)
            } else {
                playStationControls(scale: s)
            }
        }
    }

    /// DualSense: 위쪽에 방향키·버튼, 아래 가운데에 두 스틱
    @ViewBuilder private func playStationControls(scale s: CGFloat) -> some View {
        DPadView(xValue: model.dpadX, yValue: model.dpadY)
            .testerFrame(x: 169.5, y: 141, width: 100, height: 100, scale: s)
        ControllerButton(glyph: .symbol("minus"), label: "Create", glyphScale: 0.5, isPressed: model.buttonOptions)
            .testerFrame(x: 268, y: 123, width: 28, height: 20, scale: s)
        ControllerButton(glyph: .symbol("line.horizontal.3"), label: "Options", glyphScale: 0.5, isPressed: model.buttonMenu)
            .testerFrame(x: 392, y: 123, width: 28, height: 20, scale: s)
        ControllerButton(glyph: .symbol("playstation.logo"), label: "PS", glyphScale: 0.5, isPressed: model.buttonHome)
            .testerFrame(x: 330, y: 136, width: 38, height: 38, scale: s)
        ThumbstickView(direction: .left, xValue: model.leftStickX, yValue: model.leftStickY)
            .testerFrame(x: 263.5, y: 193, width: 83, height: 83, scale: s)
        ThumbstickView(direction: .right, xValue: model.rightStickX, yValue: model.rightStickY)
            .testerFrame(x: 396.5, y: 193, width: 83, height: 83, scale: s)
        ControllerButton(glyph: .symbol("triangle"), label: "△", isPressed: model.buttonY)
            .testerFrame(x: 490.5, y: 105, width: 36, height: 36, scale: s)
        ControllerButton(glyph: .symbol("square"), label: "□", isPressed: model.buttonX)
            .testerFrame(x: 454.5, y: 141, width: 36, height: 36, scale: s)
        ControllerButton(glyph: .symbol("circle"), label: "○", isPressed: model.buttonB)
            .testerFrame(x: 526.5, y: 141, width: 36, height: 36, scale: s)
        ControllerButton(glyph: .symbol("xmark"), label: "×", glyphScale: 0.46, isPressed: model.buttonA)
            .testerFrame(x: 490.5, y: 177, width: 36, height: 36, scale: s)
    }

    /// Xbox: 왼쪽 스틱이 위, 방향키와 오른쪽 스틱이 아래에 있는 비대칭 배치
    @ViewBuilder private func xboxControls(scale s: CGFloat) -> some View {
        ThumbstickView(direction: .left, xValue: model.leftStickX, yValue: model.leftStickY)
            .testerFrame(x: 175, y: 130, width: 83, height: 83, scale: s)
        DPadWell()
            .testerFrame(x: 262, y: 192, width: 90, height: 90, scale: s)
        DPadView(xValue: model.dpadX, yValue: model.dpadY)
            .testerFrame(x: 262, y: 192, width: 84, height: 84, scale: s)
        ControllerButton(glyph: .symbol("xbox.logo"), label: "Xbox", glyphScale: 0.52, isPressed: model.buttonHome)
            .testerFrame(x: 330, y: 100, width: 40, height: 40, scale: s)
        ControllerButton(glyph: .symbol("rectangle.on.rectangle"), label: "View", glyphScale: 0.5, isPressed: model.buttonOptions)
            .testerFrame(x: 288, y: 136, width: 28, height: 20, scale: s)
        ControllerButton(glyph: .symbol("line.horizontal.3"), label: "Menu", glyphScale: 0.5, isPressed: model.buttonMenu)
            .testerFrame(x: 372, y: 136, width: 28, height: 20, scale: s)
        ThumbstickView(direction: .right, xValue: model.rightStickX, yValue: model.rightStickY)
            .testerFrame(x: 398, y: 192, width: 83, height: 83, scale: s)
        ControllerButton(glyph: .text("Y"), label: "Y", glyphScale: 0.5, isPressed: model.buttonY)
            .testerFrame(x: 485, y: 94, width: 36, height: 36, scale: s)
        ControllerButton(glyph: .text("X"), label: "X", glyphScale: 0.5, isPressed: model.buttonX)
            .testerFrame(x: 449, y: 130, width: 36, height: 36, scale: s)
        ControllerButton(glyph: .text("B"), label: "B", glyphScale: 0.5, isPressed: model.buttonB)
            .testerFrame(x: 521, y: 130, width: 36, height: 36, scale: s)
        ControllerButton(glyph: .text("A"), label: "A", glyphScale: 0.5, isPressed: model.buttonA)
            .testerFrame(x: 485, y: 166, width: 36, height: 36, scale: s)
    }
}

/// 테스터 다이어그램 좌표계. 시안의 컨트롤러 영역을 660pt 폭으로 옮겼다.
enum TesterLayout {
    static let width: CGFloat = 660
    /// L1 왼쪽 끝(27)부터 R1 오른쪽 끝(633)까지
    static let controlsWidth: CGFloat = 606
    /// 트리거 줄 위(12)부터 스틱 아래(235)까지
    static let controlsTop: CGFloat = 12
    static let controlsBottom: CGFloat = 235
    /// 안내 문구 중심
    static let hintY: CGFloat = 258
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

/// 컨트롤러 몸체. 어깨는 범퍼와 안쪽 선의 이중 윤곽, 그립은 카드 아래로 이어지며 흐려진다.
private struct TesterBody: View {
    let layout: ControllerLayout
    let extent: CGFloat
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = TesterPalette(scheme: scheme)
        let fadeStart = max(min((TesterLayout.controlsBottom + 10) / extent, 0.95), 0)
        ZStack {
            TesterShell(layout: layout, outline: false).fill(palette.bodyFill)
            TesterShell(layout: layout, outline: true)
                .stroke(palette.outline, style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
        }
        .mask(LinearGradient(stops: [.init(color: .black, location: fadeStart), .init(color: .clear, location: 1)],
                             startPoint: .top, endPoint: .bottom))
        .accessibilityHidden(true)
    }
}

/// 왼쪽 절반만 그리고 x = 330 기준으로 뒤집어 붙인다.
private struct TesterShell: Shape {
    let layout: ControllerLayout
    /// true면 선만, false면 칠할 닫힌 면
    let outline: Bool

    func path(in rect: CGRect) -> Path {
        let mirror = CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: TesterLayout.width, ty: 0)
        let half: Path
        switch layout {
        case .playStation: half = outline ? Self.playStationStrokes : Self.playStationFill
        case .xbox: half = outline ? Self.xboxStrokes : Self.xboxFill
        }
        var p = half
        p.addPath(half.applying(mirror))
        let s = rect.width / TesterLayout.width
        return p.applying(CGAffineTransform(scaleX: s, y: s))
    }

    // MARK: DualSense

    private static var playStationStrokes: Path {
        var p = Path()
        // 어깨 범퍼(L1 아래)
        p.move(to: pt(141, 73))
        p.addCurve(to: pt(157, 57.5), control1: pt(144, 65), control2: pt(149, 58.5))
        p.addCurve(to: pt(207, 56), control1: pt(174, 55.5), control2: pt(192, 55))
        p.addCurve(to: pt(224, 68), control1: pt(216, 56.5), control2: pt(221, 61))
        // 상판 윗변
        p.addCurve(to: pt(330, 62.5), control1: pt(262, 64.5), control2: pt(300, 62.5))
        // 안쪽 어깨선 → 터치패드 옆선 → 스틱 하우징
        p.move(to: pt(137, 78.5))
        p.addCurve(to: pt(153, 70.5), control1: pt(141, 73.5), control2: pt(146, 70.5))
        p.addLine(to: pt(207, 70.5))
        p.addCurve(to: pt(221, 80), control1: pt(214, 70.5), control2: pt(219, 74))
        p.addCurve(to: pt(240, 133), control1: pt(226, 97), control2: pt(234, 117))
        p.addCurve(to: pt(249, 154), control1: pt(243, 142), control2: pt(245.5, 149))
        // 바깥 그립
        p.move(to: pt(137, 78.5))
        p.addCurve(to: pt(104, 133), control1: pt(124, 91), control2: pt(113, 110))
        p.addCurve(to: pt(79, 214), control1: pt(95, 158), control2: pt(86, 186))
        p.addCurve(to: pt(57, 340), control1: pt(70, 250), control2: pt(61, 300))
        // 그립 안쪽
        p.move(to: pt(146, 340))
        p.addCurve(to: pt(162, 252), control1: pt(148, 305), control2: pt(153, 272))
        p.addCurve(to: pt(222.5, 200), control1: pt(175, 228), control2: pt(198, 207))
        return p
    }

    /// 왼쪽 절반의 면(가운데 330에서 닫힌다).
    private static var playStationFill: Path {
        var p = Path()
        p.move(to: pt(330, 62.5))
        p.addCurve(to: pt(224, 68), control1: pt(300, 62.5), control2: pt(262, 64.5))
        p.addCurve(to: pt(207, 56), control1: pt(221, 61), control2: pt(216, 56.5))
        p.addCurve(to: pt(157, 57.5), control1: pt(192, 55), control2: pt(174, 55.5))
        p.addCurve(to: pt(141, 73), control1: pt(149, 58.5), control2: pt(144, 65))
        p.addLine(to: pt(137, 78.5))
        p.addCurve(to: pt(104, 133), control1: pt(124, 91), control2: pt(113, 110))
        p.addCurve(to: pt(79, 214), control1: pt(95, 158), control2: pt(86, 186))
        p.addCurve(to: pt(57, 340), control1: pt(70, 250), control2: pt(61, 300))
        p.addLine(to: pt(146, 340))
        p.addCurve(to: pt(162, 252), control1: pt(148, 305), control2: pt(153, 272))
        p.addCurve(to: pt(222.5, 200), control1: pt(175, 228), control2: pt(198, 207))
        p.addCurve(to: pt(330, 262), control1: pt(240, 250), control2: pt(296, 262))
        p.closeSubpath()
        return p
    }

    // MARK: Xbox

    private static var xboxStrokes: Path {
        var p = Path()
        // 어깨 범퍼(LB 아래). DualSense보다 넓고 둥글게 감싼다.
        p.move(to: pt(122, 84))
        p.addCurve(to: pt(150, 60), control1: pt(127, 72), control2: pt(137, 62))
        p.addCurve(to: pt(222, 58), control1: pt(175, 57), control2: pt(200, 56))
        p.addCurve(to: pt(246, 70), control1: pt(234, 59), control2: pt(242, 63))
        // 상판 윗변. 가운데 Xbox 버튼 자리가 살짝 솟는다.
        p.addCurve(to: pt(300, 74), control1: pt(265, 75), control2: pt(285, 75))
        p.addCurve(to: pt(330, 66), control1: pt(312, 73), control2: pt(318, 66))
        // 안쪽 어깨선
        p.move(to: pt(114, 96))
        p.addCurve(to: pt(146, 73), control1: pt(121, 84), control2: pt(131, 75))
        p.addLine(to: pt(222, 72))
        p.addCurve(to: pt(252, 71.3), control1: pt(236, 72), control2: pt(246, 72))
        // 바깥 그립
        p.move(to: pt(122, 84))
        p.addCurve(to: pt(100, 130), control1: pt(112, 97), control2: pt(105, 112))
        p.addCurve(to: pt(82, 212), control1: pt(93, 158), control2: pt(88, 186))
        p.addCurve(to: pt(60, 340), control1: pt(74, 250), control2: pt(64, 300))
        // 그립 안쪽 → 방향키 홈
        p.move(to: pt(150, 340))
        p.addCurve(to: pt(168, 262), control1: pt(152, 305), control2: pt(158, 280))
        p.addCurve(to: pt(224, 216.5), control1: pt(180, 240), control2: pt(200, 222))
        return p
    }

    private static var xboxFill: Path {
        var p = Path()
        p.move(to: pt(330, 66))
        p.addCurve(to: pt(300, 74), control1: pt(318, 66), control2: pt(312, 73))
        p.addCurve(to: pt(246, 70), control1: pt(285, 75), control2: pt(265, 75))
        p.addCurve(to: pt(222, 58), control1: pt(242, 63), control2: pt(234, 59))
        p.addCurve(to: pt(150, 60), control1: pt(200, 56), control2: pt(175, 57))
        p.addCurve(to: pt(122, 84), control1: pt(137, 62), control2: pt(127, 72))
        p.addCurve(to: pt(100, 130), control1: pt(112, 97), control2: pt(105, 112))
        p.addCurve(to: pt(82, 212), control1: pt(93, 158), control2: pt(88, 186))
        p.addCurve(to: pt(60, 340), control1: pt(74, 250), control2: pt(64, 300))
        p.addLine(to: pt(150, 340))
        p.addCurve(to: pt(168, 262), control1: pt(152, 305), control2: pt(158, 280))
        p.addCurve(to: pt(224, 216.5), control1: pt(180, 240), control2: pt(200, 222))
        p.addCurve(to: pt(330, 262), control1: pt(240, 250), control2: pt(296, 262))
        p.closeSubpath()
        return p
    }

    private static func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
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
