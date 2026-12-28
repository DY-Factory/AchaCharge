import SwiftUI
import GameController
import ControllerKit

final class MacTesterModel: ObservableObject {
    static let shared = MacTesterModel()

    @Published var isConnected: Bool = false
    @Published var batteryLevel: Float = 0.0
    @Published var vendorName: String = ""
    @Published var hasBatteryInfo: Bool = false
    @Published var layout: ControllerLayout = .playStation

    @Published var buttonA: Bool = false
    @Published var buttonB: Bool = false
    @Published var buttonX: Bool = false
    @Published var buttonY: Bool = false

    @Published var buttonL1: Bool = false
    @Published var buttonR1: Bool = false

    @Published var triggerL2: Float = 0.0
    @Published var triggerR2: Float = 0.0

    @Published var dpadX: Float = 0.0
    @Published var dpadY: Float = 0.0
    @Published var leftStickX: Float = 0.0
    @Published var leftStickY: Float = 0.0
    @Published var rightStickX: Float = 0.0
    @Published var rightStickY: Float = 0.0
    @Published var buttonL3: Bool = false
    @Published var buttonR3: Bool = false

    @Published var touchPrimary: CGPoint?
    @Published var touchSecondary: CGPoint?
    @Published var touchpadPressed: Bool = false

    @Published var buttonOptions: Bool = false
    @Published var buttonMenu: Bool = false
    @Published var buttonHome: Bool = false

    private let manager = GameControllerManager.shared
    private let connectsToManager: Bool
    private var activeConsumers: Int = 0

    init(connectsToManager: Bool = true) {
        self.connectsToManager = connectsToManager
        guard connectsToManager else { return }
        GCController.shouldMonitorBackgroundEvents = true
        manager.addDelegate(self)
        manager.inputDelegate = self
        syncConnectedControllerState()
    }

    func startListening() {
        guard connectsToManager else { return }
        activeConsumers += 1
        GCController.shouldMonitorBackgroundEvents = true
        manager.allowsSystemGestures = false
        manager.inputDelegate = self
        manager.setupControllerInputHandlers()
        syncConnectedControllerState()
    }

    func stopListening() {
        guard connectsToManager else { return }
        activeConsumers = max(0, activeConsumers - 1)
        if activeConsumers == 0 {
            manager.allowsSystemGestures = true
        }
    }

    private func syncConnectedControllerState() {
        if let controller = manager.getControlelrInfo() {
            isConnected = true
            vendorName = controller.vendorName
            batteryLevel = controller.batteryLevel
            hasBatteryInfo = !(controller.batteryState == .unknown && controller.batteryLevel == 0)
            layout = controller.layout
        } else {
            isConnected = false
            resetAllButtonStates()
        }
    }

    #if DEBUG
    static func snapshotMock(xbox: Bool) -> MacTesterModel {
        let m = MacTesterModel(connectsToManager: false)
        m.isConnected = true
        m.vendorName = xbox ? "Xbox Wireless Controller" : "DualSense Wireless Controller"
        m.batteryLevel = 0.72
        m.hasBatteryInfo = true
        m.layout = xbox ? .xbox : .playStation
        m.buttonA = true
        m.dpadY = 1.0
        m.triggerL2 = 0.64
        m.leftStickX = 0.35
        m.leftStickY = 0.30
        m.buttonL3 = true
        m.buttonR3 = true
        if !xbox {
            m.touchPrimary = CGPoint(x: 0.45, y: 0.2)
            m.touchSecondary = CGPoint(x: -0.4, y: -0.35)
            m.touchpadPressed = true
        }
        return m
    }
    #endif

    private func resetAllButtonStates() {
        buttonA = false
        buttonB = false
        buttonX = false
        buttonY = false
        buttonL1 = false
        buttonR1 = false
        triggerL2 = 0.0
        triggerR2 = 0.0
        dpadX = 0.0
        dpadY = 0.0
        leftStickX = 0.0
        leftStickY = 0.0
        rightStickX = 0.0
        rightStickY = 0.0
        buttonL3 = false
        buttonR3 = false
        touchPrimary = nil
        touchSecondary = nil
        touchpadPressed = false
        buttonOptions = false
        buttonMenu = false
        buttonHome = false
    }
}

extension MacTesterModel: GameControllerDelegate {
    func didConnectedController() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.isConnected = true
            self.manager.inputDelegate = self
            self.manager.setupControllerInputHandlers()
            if let controller = self.manager.getControlelrInfo() {
                self.vendorName = controller.vendorName
                self.batteryLevel = controller.batteryLevel
                self.hasBatteryInfo = !(controller.batteryState == .unknown && controller.batteryLevel == 0)
                self.layout = controller.layout
            }
        }
    }

    func didDisConnectedController() {
        DispatchQueue.main.async { [weak self] in
            self?.isConnected = false
            self?.resetAllButtonStates()
        }
    }
}

extension MacTesterModel: ControllerInputDelegate {
    func didUpdateControllerInput(input: ControllerInput) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            switch input {
            case .faceButton(let button, let pressed):
                switch button {
                case .a: self.buttonA = pressed
                case .b: self.buttonB = pressed
                case .x: self.buttonX = pressed
                case .y: self.buttonY = pressed
                }
            case .shoulder(let button, let pressed):
                switch button {
                case .l1: self.buttonL1 = pressed
                case .r1: self.buttonR1 = pressed
                }
            case .trigger(let button, let value):
                switch button {
                case .l2: self.triggerL2 = value
                case .r2: self.triggerR2 = value
                }
            case .dpad(let x, let y):
                self.dpadX = x
                self.dpadY = y
            case .thumbstick(let x, let y, let isLeft):
                if isLeft {
                    self.leftStickX = x
                    self.leftStickY = y
                } else {
                    self.rightStickX = x
                    self.rightStickY = y
                }
            case .thumbstickButton(let isLeft, let pressed):
                if isLeft {
                    self.buttonL3 = pressed
                } else {
                    self.buttonR3 = pressed
                }
            case .touchpad(let x, let y, let isPrimary):
                let point = (x == 0 && y == 0) ? nil : CGPoint(x: CGFloat(x), y: CGFloat(y))
                if isPrimary {
                    self.touchPrimary = point
                } else {
                    self.touchSecondary = point
                }
            case .touchpadButton(let pressed):
                self.touchpadPressed = pressed
            case .auxiliary(let button, let pressed):
                switch button {
                case .options: self.buttonOptions = pressed
                case .menu: self.buttonMenu = pressed
                case .home: self.buttonHome = pressed
                }
            }
        }
    }
}

struct MacTesterView: View {
    @ObservedObject private var model: MacTesterModel
    private let isSnapshot: Bool

    init(model: MacTesterModel? = nil) {
        self._model = ObservedObject(wrappedValue: model ?? .shared)
        self.isSnapshot = model != nil
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let side = min(max(size.width * 0.24, 185), 220)
            let area = CGRect(x: 20 + side + 20, y: 48, width: max(size.width - side - 60, 260), height: max(size.height - 64, 220))
            let span = TesterLayout.hintY + 14 - TesterLayout.controlsTop
            let scale = max(min(area.width / TesterLayout.controlsWidth, area.height / span, 1.45), 0.35)
            let origin = CGPoint(
                x: area.midX - TesterLayout.width / 2 * scale,
                y: area.minY + (area.height - span * scale) / 2 - TesterLayout.controlsTop * scale
            )
            let extent = min((size.height - origin.y) / scale, TesterLayout.hintY + 24)

            ZStack(alignment: .topLeading) {
                MacControllerDiagramView(model: model, scale: scale, extent: extent)
                    .frame(width: TesterLayout.width * scale, height: extent * scale, alignment: .topLeading)
                    .offset(x: origin.x, y: origin.y)

                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(AppTheme.mint)
                            .frame(width: 4, height: 18)
                        Text(MacCopy.isKorean ? "컨트롤러 테스터" : "Controller Tester")
                            .font(.title3.bold())
                            .foregroundColor(.white)
                    }
                    deviceCard
                    stickReadoutCard
                }
                .frame(width: side, alignment: .leading)
                .padding(.leading, 20)
                .padding(.top, 18)

                if model.isConnected && model.hasBatteryInfo {
                    HStack(spacing: 7) {
                        MacBatteryGlyph(level: model.batteryLevel)
                        Text("\(Int((model.batteryLevel * 100).rounded()))%")
                            .monospacedDigit()
                            .foregroundColor(.white)
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, 22)
                    .padding(.top, 20)
                }

                HStack(spacing: 7) {
                    Circle().fill(AppTheme.mint).frame(width: 7, height: 7)
                    Text(MacCopy.isKorean ? "버튼·스틱·트리거를 움직이면 입력이 표시돼요" : "Press buttons or move sticks to inspect inputs")
                        .font(.footnote)
                        .foregroundColor(AppTheme.muted)
                }
                .fixedSize()
                .position(x: area.midX, y: origin.y + TesterLayout.hintY * scale)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .appCard()
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .padding(14)
        }
        .background(AppTheme.background)
        .preferredColorScheme(.dark)
        .onAppear { if !isSnapshot { model.startListening() } }
        .onDisappear { if !isSnapshot { model.stopListening() } }
    }

    private var deviceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(model.isConnected ? model.vendorName : (MacCopy.isKorean ? "컨트롤러 연결 안됨" : "Controller not connected"))
                .font(.headline)
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 7) {
                Circle().fill(model.isConnected ? AppTheme.mint : AppTheme.muted).frame(width: 8, height: 8)
                Text(model.isConnected
                     ? (MacCopy.isKorean ? "연결됨" : "Connected")
                     : (MacCopy.isKorean ? "연결 대기" : "Waiting"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(model.isConnected ? AppTheme.mint : AppTheme.muted)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.border.opacity(0.35), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var stickReadoutCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(MacCopy.isKorean ? "스틱 드리프트 수치" : "Stick Drift Readout")
                .font(.caption.weight(.bold))
                .foregroundColor(AppTheme.mint)
            stickRow("L", x: model.leftStickX, y: model.leftStickY)
            stickRow("R", x: model.rightStickX, y: model.rightStickY)
            Divider().overlay(Color.white.opacity(0.08))
            HStack {
                Text(model.layout == .xbox ? "LT" : "L2").font(.caption2.bold()).foregroundColor(AppTheme.muted)
                Text(String(format: "%3.0f%%", model.triggerL2 * 100)).font(.caption2.monospacedDigit()).foregroundColor(.white)
                Spacer()
                Text(model.layout == .xbox ? "RT" : "R2").font(.caption2.bold()).foregroundColor(AppTheme.muted)
                Text(String(format: "%3.0f%%", model.triggerR2 * 100)).font(.caption2.monospacedDigit()).foregroundColor(.white)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.border.opacity(0.28), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func stickRow(_ label: String, x: Float, y: Float) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.caption2.bold())
                .foregroundColor(AppTheme.muted)
                .frame(width: 14, alignment: .leading)
            Text(String(format: "X %+.2f", x))
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundColor(abs(x) > 0.05 ? AppTheme.mint : .white.opacity(0.85))
            Spacer()
            Text(String(format: "Y %+.2f", y))
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundColor(abs(y) > 0.05 ? AppTheme.mint : .white.opacity(0.85))
        }
    }
}

struct MacControllerDiagramView: View {
    @ObservedObject var model: MacTesterModel
    let scale: CGFloat
    let extent: CGFloat

    var body: some View {
        let s = scale
        let xbox = model.layout == .xbox
        ZStack(alignment: .topLeading) {
            MacTesterBody(layout: model.layout, extent: extent)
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

    @ViewBuilder private func playStationControls(scale s: CGFloat) -> some View {
        MacTouchpadView(primary: model.touchPrimary, secondary: model.touchSecondary, isPressed: model.touchpadPressed)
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

    @ViewBuilder private func xboxControls(scale s: CGFloat) -> some View {
        ThumbstickView(direction: .left, xValue: model.leftStickX, yValue: model.leftStickY, isPressed: model.buttonL3)
            .testerFrame(x: 186, y: 124, width: 76, height: 76, scale: s)
        Circle()
            .fill(AppTheme.background.opacity(0.55))
            .overlay(Circle().stroke(TesterPalette(scheme: .dark).outline, lineWidth: 1))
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

private struct MacTesterBody: View {
    let layout: ControllerLayout
    let extent: CGFloat

    var body: some View {
        let palette = TesterPalette(scheme: .dark)
        let fadeStart = max(min((TesterLayout.controlsBottom + 10) / extent, 0.95), 0)
        let shell = MacTesterShell(layout: layout)
        ZStack {
            shell.fill(palette.bodyFill)
            shell.stroke(palette.outline, style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
        }
        .mask(LinearGradient(stops: [.init(color: .black, location: fadeStart), .init(color: .clear, location: 1)],
                             startPoint: .top, endPoint: .bottom))
    }
}

private struct MacTesterShell: Shape {
    let layout: ControllerLayout

    func path(in rect: CGRect) -> Path {
        let half = layout == .xbox ? Self.xbox : Self.playStation
        let points = half + half.reversed().dropFirst().dropLast().map { CGPoint(x: TesterLayout.width - $0.x, y: $0.y) }
        let s = rect.width / TesterLayout.width
        return Self.smoothClosed(points).applying(CGAffineTransform(scaleX: s, y: s))
    }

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
    ].map { CGPoint(x: $0.0, y: $0.1) }

    private static let xbox: [CGPoint] = [
        (330, 52.2), (238.3, 53.6), (231.9, 50), (218.9, 50), (190.9, 55.8), (172.2, 64.4), (155, 79.5), (142.7, 94.6),
        (110.4, 151.4), (86.7, 203.8), (65.1, 264.9), (52.9, 314.5), (50, 335.4), (50, 366.3), (52.9, 382.1),
        (62.9, 406.6), (69.4, 415.2), (80.2, 424.5), (93.9, 431), (101.8, 432.4), (110.4, 430.3), (124.8, 420.2),
        (135.5, 410.2), (155, 385.7), (169.3, 363.4), (195.9, 314.5), (206, 305.9), (222.5, 299.4), (262, 300),
        (330, 300),
    ].map { CGPoint(x: $0.0, y: $0.1) }
}

private struct MacTouchpadView: View {
    let primary: CGPoint?
    let secondary: CGPoint?
    let isPressed: Bool

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let shape = MacTouchpadShape()
            let dot = size.width * 0.07
            ZStack(alignment: .topLeading) {
                if isPressed {
                    shape.fill(AppTheme.mint.opacity(0.28))
                    shape.stroke(AppTheme.mint, lineWidth: 1.4)
                } else {
                    shape.fill(AppTheme.background.opacity(0.45))
                    shape.stroke(TesterPalette(scheme: .dark).outline, lineWidth: 1.2)
                }
                ForEach(Array([primary, secondary].compactMap { $0 }.enumerated()), id: \.offset) { _, touch in
                    Circle().fill(AppTheme.mint)
                        .frame(width: dot, height: dot)
                        .shadow(color: AppTheme.mint.opacity(0.55), radius: dot * 0.35)
                        .position(
                            x: dot / 2 + (size.width - dot) * (min(max(touch.x, -1), 1) + 1) / 2,
                            y: dot / 2 + (size.height - dot) * (1 - min(max(touch.y, -1), 1)) / 2
                        )
                }
            }
            .clipShape(shape)
        }
    }
}

private struct MacTouchpadShape: Shape {
    func path(in rect: CGRect) -> Path {
        let inset = rect.width * 0.1
        let radius = rect.height * 0.2
        let corners = [
            CGPoint(x: rect.maxX, y: rect.minY),
            CGPoint(x: rect.maxX - inset, y: rect.maxY),
            CGPoint(x: rect.minX + inset, y: rect.maxY),
            CGPoint(x: rect.minX, y: rect.minY),
        ]
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        for i in 0..<4 {
            p.addArc(tangent1End: corners[i], tangent2End: corners[(i + 1) % 4], radius: radius)
        }
        p.closeSubpath()
        return p
    }
}

private struct MacBatteryGlyph: View {
    let level: Float

    var body: some View {
        HStack(spacing: 1.5) {
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .stroke(Color.white.opacity(0.8), lineWidth: 1.6)
                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                    .fill(AppTheme.batteryColor(level))
                    .frame(width: max(3, 19 * CGFloat(min(max(level, 0), 1))))
                    .padding(2.5)
            }
            .frame(width: 25, height: 13.5)
            RoundedRectangle(cornerRadius: 1, style: .continuous)
                .fill(Color.white.opacity(0.8))
                .frame(width: 2.5, height: 5.5)
        }
    }
}
