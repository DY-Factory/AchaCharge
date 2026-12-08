import SwiftUI
import AppKit
import GameController

@main
struct AchaChargeMacApp: App {
    @NSApplicationDelegateAdaptor(MacAppDelegate.self) private var appDelegate
    @StateObject private var monitor = MacControllerMonitor()

    var body: some Scene {
        MenuBarExtra {
            MenuBarContentView(monitor: monitor)
        } label: {
            menuBarLabel
        }
        .menuBarExtraStyle(.window)

        Window(MacCopy.isKorean ? "아차 충전 ! 테스터" : "Ah Charge! Tester", id: "tester") {
            MacTesterView()
                .frame(minWidth: 720, minHeight: 420)
        }
        .defaultSize(width: 880, height: 500)
        .windowResizability(.contentMinSize)
    }

    private var menuBarLabel: some View {
        HStack(spacing: 4) {
            Image(systemName: monitor.menuBarSymbolName)
            if let percentText = monitor.menuBarPercentText {
                Text(percentText)
                    .monospacedDigit()
            }
        }
    }
}

final class MacAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "ACMacSnapshot") {
            Task { @MainActor in
                let outDir = FileManager.default.temporaryDirectory.appendingPathComponent("ac-mac-snapshots")
                MacSnapshotExporter.exportAll(to: outDir)
                print("EXPORTED_DIR=\(outDir.path)")
                NSApp.terminate(nil)
            }
            return
        }
        #endif
        // 메뉴 막대 백그라운드 상태에서도 컨트롤러 연결/해제 및 배터리 이벤트를 받는다.
        GCController.shouldMonitorBackgroundEvents = true
        MacNotificationManager.shared.configure()
        Task { @MainActor in
            await MacStoreManager.shared.start()
            MacOverlayManager.shared.restoreIfNeeded()
            #if DEBUG
            // 스크린샷·QA: 시작하자마자 페이월 창을 연다.
            if UserDefaults.standard.bool(forKey: "ACPaywall") {
                MacPaywallWindow.show()
            }
            #endif
        }
    }
}
