import AppKit
import Combine
import SwiftUI

enum MacOverlaySizePreset: String, CaseIterable, Identifiable {
    case small
    case medium
    case large

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .small: return "S"
        case .medium: return "M"
        case .large: return "L"
        }
    }

    var panelSize: CGSize {
        switch self {
        case .small: return CGSize(width: 340, height: 210)
        case .medium: return CGSize(width: 460, height: 280)
        case .large: return CGSize(width: 600, height: 360)
        }
    }
}

final class MacTesterOverlayPanel: NSPanel {
    override var canBecomeKey: Bool { !ignoresMouseEvents }
    override var canBecomeMain: Bool { false }
}

final class MacOverlayContainerView: NSView {
    var onHoverChanged: ((Bool) -> Void)?
    private var hoverTrackingArea: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverTrackingArea {
            removeTrackingArea(hoverTrackingArea)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        hoverTrackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        onHoverChanged?(true)
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        onHoverChanged?(false)
    }
}

@MainActor
final class MacOverlayManager: NSObject, ObservableObject {
    static let shared = MacOverlayManager()

    @Published private(set) var isVisible: Bool = false
    @Published var backgroundOpacity: Double {
        didSet {
            let clamped = max(0.0, min(1.0, backgroundOpacity))
            if clamped != backgroundOpacity {
                backgroundOpacity = clamped
                return
            }
            defaults.set(clamped, forKey: Keys.opacity)
            updatePanelAppearance()
        }
    }
    @Published var isClickThrough: Bool {
        didSet {
            defaults.set(isClickThrough, forKey: Keys.clickThrough)
            if isClickThrough {
                isHoveringPanel = false
            }
            updatePanelInteraction()
        }
    }
    @Published var sizePreset: MacOverlaySizePreset {
        didSet {
            defaults.set(sizePreset.rawValue, forKey: Keys.sizePreset)
            resizePanelIfNeeded()
        }
    }
    @Published var isHoveringPanel: Bool = false

    var opacityPercent: Int {
        Int((backgroundOpacity * 100).rounded())
    }

    private let defaults = UserDefaults.standard
    private let testerModel: MacTesterModel
    private var panel: MacTesterOverlayPanel?
    private var isUpdatingFrameProgrammatically = false
    private var isListeningToTester = false
    private var proSubscription: AnyCancellable?

    private enum Keys {
        static let isVisible = "mac.overlay.isVisible"
        static let opacity = "mac.overlay.opacity"
        static let clickThrough = "mac.overlay.clickThrough"
        static let sizePreset = "mac.overlay.sizePreset"
        static let hasSavedOrigin = "mac.overlay.hasSavedOrigin"
        static let originX = "mac.overlay.originX"
        static let originY = "mac.overlay.originY"
    }

    private init(testerModel: MacTesterModel = .shared) {
        self.testerModel = testerModel
        defaults.register(defaults: [
            Keys.isVisible: false,
            Keys.opacity: 0.50,
            Keys.clickThrough: false,
            Keys.sizePreset: MacOverlaySizePreset.medium.rawValue,
            Keys.hasSavedOrigin: false
        ])
        self.backgroundOpacity = max(0.0, min(1.0, defaults.double(forKey: Keys.opacity)))
        self.isClickThrough = defaults.bool(forKey: Keys.clickThrough)
        self.sizePreset = MacOverlaySizePreset(rawValue: defaults.string(forKey: Keys.sizePreset) ?? "") ?? .medium
        super.init()
        // 환불 등으로 Pro 권한이 사라지면 떠 있던 오버레이를 닫는다.
        proSubscription = MacStoreManager.shared.$isProActive.sink { [weak self] isPro in
            guard let self, !isPro, self.isVisible else { return }
            self.hide()
        }
    }

    /// 권한 확인이 끝난 뒤 호출한다.
    func restoreIfNeeded() {
        guard MacStoreManager.shared.isProActive else { return }
        if defaults.bool(forKey: Keys.isVisible) {
            show()
        }
    }

    func setVisible(_ visible: Bool) {
        if visible {
            show()
        } else {
            hide()
        }
    }

    func toggle() {
        setVisible(!isVisible)
    }

    func show() {
        guard MacStoreManager.shared.isProActive else { return }
        if panel == nil {
            createPanel()
        }
        guard let panel else { return }

        updatePanelAppearance()
        updatePanelInteraction()

        if !isListeningToTester {
            testerModel.startListening()
            isListeningToTester = true
        }

        panel.orderFrontRegardless()
        isVisible = true
        defaults.set(true, forKey: Keys.isVisible)
    }

    func hide() {
        isHoveringPanel = false
        panel?.orderOut(nil)
        if isListeningToTester {
            testerModel.stopListening()
            isListeningToTester = false
        }
        isVisible = false
        defaults.set(false, forKey: Keys.isVisible)
    }

    func resetPosition() {
        defaults.set(false, forKey: Keys.hasSavedOrigin)
        let size = sizePreset.panelSize
        let origin = defaultOrigin(for: size)
        guard let panel else { return }
        applyFrame(CGRect(origin: origin, size: size), to: panel, persist: true)
    }

    private func createPanel() {
        let size = sizePreset.panelSize
        let origin = restoredOrigin(for: size)
        let frame = CGRect(origin: origin, size: size)

        let panel = MacTesterOverlayPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.delegate = self
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = true
        panel.hidesOnDeactivate = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        panel.appearance = NSAppearance(named: .darkAqua)

        let container = MacOverlayContainerView(frame: CGRect(origin: .zero, size: size))
        container.autoresizingMask = [.width, .height]
        container.onHoverChanged = { [weak self] hovering in
            Task { @MainActor [weak self] in
                guard let self, !self.isClickThrough else { return }
                self.isHoveringPanel = hovering
            }
        }

        let hostingView = NSHostingView(
            rootView: MacTesterOverlayView(overlay: self, model: testerModel)
        )
        hostingView.frame = container.bounds
        hostingView.autoresizingMask = [.width, .height]
        container.addSubview(hostingView)

        panel.contentView = container
        self.panel = panel
    }

    private func updatePanelAppearance() {
        guard let panel else { return }
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
    }

    private func updatePanelInteraction() {
        guard let panel else { return }
        panel.ignoresMouseEvents = isClickThrough
        panel.isMovableByWindowBackground = !isClickThrough
    }

    private func resizePanelIfNeeded() {
        guard let panel else { return }
        let newSize = sizePreset.panelSize
        let oldFrame = panel.frame
        let centeredOrigin = CGPoint(
            x: oldFrame.midX - newSize.width / 2,
            y: oldFrame.midY - newSize.height / 2
        )
        let clampedOrigin = clampOrigin(centeredOrigin, size: newSize, preferredScreen: panel.screen)
        applyFrame(CGRect(origin: clampedOrigin, size: newSize), to: panel, persist: true)
    }

    private func applyFrame(_ frame: CGRect, to panel: NSPanel, persist: Bool) {
        isUpdatingFrameProgrammatically = true
        panel.setFrame(frame, display: true)
        isUpdatingFrameProgrammatically = false
        if persist {
            saveOrigin(frame.origin)
        }
    }

    private func restoredOrigin(for size: CGSize) -> CGPoint {
        guard defaults.bool(forKey: Keys.hasSavedOrigin) else {
            return defaultOrigin(for: size)
        }
        let saved = CGPoint(
            x: defaults.double(forKey: Keys.originX),
            y: defaults.double(forKey: Keys.originY)
        )
        return clampOrigin(saved, size: size, preferredScreen: nil)
    }

    private func defaultOrigin(for size: CGSize) -> CGPoint {
        let screenFrame = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame
            ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        let margin: CGFloat = 24
        return CGPoint(
            x: screenFrame.maxX - size.width - margin,
            y: screenFrame.minY + margin
        )
    }

    private func clampOrigin(_ origin: CGPoint, size: CGSize, preferredScreen: NSScreen?) -> CGPoint {
        let rect = CGRect(origin: origin, size: size)
        let screens = NSScreen.screens
        let targetScreen = preferredScreen
            ?? screens.first(where: { $0.visibleFrame.intersects(rect) })
            ?? NSScreen.main
            ?? screens.first

        guard let visible = targetScreen?.visibleFrame else { return origin }
        let clampedX = min(max(origin.x, visible.minX), max(visible.minX, visible.maxX - size.width))
        let clampedY = min(max(origin.y, visible.minY), max(visible.minY, visible.maxY - size.height))
        return CGPoint(x: clampedX, y: clampedY)
    }

    private func saveOrigin(_ origin: CGPoint) {
        defaults.set(true, forKey: Keys.hasSavedOrigin)
        defaults.set(Double(origin.x), forKey: Keys.originX)
        defaults.set(Double(origin.y), forKey: Keys.originY)
    }
}

extension MacOverlayManager: NSWindowDelegate {
    nonisolated func windowDidMove(_ notification: Notification) {
        Task { @MainActor [weak self] in
            guard let self,
                  !self.isUpdatingFrameProgrammatically,
                  let panel = self.panel else { return }
            self.saveOrigin(panel.frame.origin)
        }
    }

    nonisolated func windowWillClose(_ notification: Notification) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.hide()
        }
    }
}
