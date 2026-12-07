#if DEBUG
import SwiftUI
import AppKit

@MainActor
enum MacSnapshotExporter {
    static func exportAll(to directory: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        for (lang, isKo) in [("ko", true), ("en", false)] {
            MacCopy.forceKorean = isKo

            let connectedMonitor = MacControllerMonitor.snapshotMock(connected: true, batteryLevel: 0.72, isCharging: false)
            renderViaHostingWindow(
                MenuBarContentView(monitor: connectedMonitor, hidePermissionBanner: true)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)),
                size: CGSize(width: 332, height: 500),
                autoFitHeight: true,
                to: directory.appendingPathComponent("\(lang)-popover-connected.png")
            )

            let disconnectedMonitor = MacControllerMonitor.snapshotMock(connected: false)
            renderViaHostingWindow(
                MenuBarContentView(monitor: disconnectedMonitor, hidePermissionBanner: true)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)),
                size: CGSize(width: 332, height: 560),
                autoFitHeight: true,
                to: directory.appendingPathComponent("\(lang)-popover-disconnected.png")
            )

            renderViaHostingWindow(
                MacTesterView(model: .snapshotMock(xbox: false))
                    .frame(width: 900, height: 520),
                size: CGSize(width: 900, height: 520),
                autoFitHeight: false,
                to: directory.appendingPathComponent("\(lang)-tester-dualsense.png")
            )

            renderViaHostingWindow(
                MacTesterView(model: .snapshotMock(xbox: true))
                    .frame(width: 900, height: 520),
                size: CGSize(width: 900, height: 520),
                autoFitHeight: false,
                to: directory.appendingPathComponent("\(lang)-tester-xbox.png")
            )
        }
    }

    private static func renderViaHostingWindow<V: View>(_ view: V, size: CGSize, autoFitHeight: Bool, to url: URL) {
        let host = NSHostingView(rootView: view.environment(\.colorScheme, .dark))
        host.appearance = NSAppearance(named: .darkAqua)
        host.frame = CGRect(origin: .zero, size: size)
        host.layoutSubtreeIfNeeded()

        let finalSize: CGSize
        if autoFitHeight {
            let fit = host.fittingSize
            finalSize = CGSize(width: size.width, height: max(fit.height, 200))
        } else {
            finalSize = size
        }

        let window = NSWindow(
            contentRect: CGRect(origin: CGPoint(x: -4000, y: -4000), size: finalSize),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = .clear
        window.isOpaque = false
        host.frame = CGRect(origin: .zero, size: finalSize)
        window.contentView = host
        window.orderBack(nil)
        host.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.08))

        let scale: CGFloat = 2.0
        let pixelW = Int(finalSize.width * scale)
        let pixelH = Int(finalSize.height * scale)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixelW,
            pixelsHigh: pixelH,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            window.close()
            return
        }
        rep.size = finalSize
        host.cacheDisplay(in: host.bounds, to: rep)
        if let png = rep.representation(using: .png, properties: [:]) {
            try? png.write(to: url)
        }
        window.close()
    }
}
#endif
