import SwiftUI
import AppKit

struct MenuBarContentView: View {
    @ObservedObject var monitor: MacControllerMonitor
    var hidePermissionBanner: Bool = false
    @ObservedObject private var notifications = MacNotificationManager.shared
    @ObservedObject private var overlay = MacOverlayManager.shared
    @ObservedObject private var store = MacStoreManager.shared
    @Environment(\.openWindow) private var openWindow

    private let bgColor = Color(red: 0x15 / 255.0, green: 0x1A / 255.0, blue: 0x21 / 255.0)
    private let cardColor = Color(red: 0x20 / 255.0, green: 0x28 / 255.0, blue: 0x32 / 255.0)
    private let mintColor = Color(red: 0x59 / 255.0, green: 0xDD / 255.0, blue: 0xB5 / 255.0)
    private let mutedColor = Color(red: 0xB0 / 255.0, green: 0xBE / 255.0, blue: 0xC4 / 255.0)

    var body: some View {
        VStack(spacing: 14) {
            headerRow
            statusCard
            testerLaunchButton
            overlayControlCard
            notificationCard
            proRow
            footerRow
        }
        .padding(16)
        .frame(width: 332)
        .background(bgColor)
        .preferredColorScheme(.dark)
        .onAppear {
            guard !hidePermissionBanner else { return }
            monitor.refreshControllerInfo()
            monitor.refreshLaunchAtLoginStatus()
            Task { await notifications.refreshAuthorizationStatus() }
            // 구독 만료는 Transaction.updates로 오지 않으므로 열 때마다 확인한다.
            Task { await store.refreshEntitlements() }
        }
    }

    private var headerRow: some View {
        HStack {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(mintColor)
                    .frame(width: 4, height: 16)
                Text(MacCopy.isKorean ? "아차 충전 !" : "Ah Charge!")
                    .font(.headline.weight(.bold))
                    .foregroundColor(.white)
            }
            Spacer()
            Button {
                monitor.refreshControllerInfo()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(mintColor)
                    .frame(width: 28, height: 28)
                    .background(cardColor, in: RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
            .help(MacCopy.isKorean ? "배터리 새로고침" : "Refresh battery")
        }
    }

    private var statusCard: some View {
        VStack(spacing: 12) {
            if monitor.isConnected {
                HStack(alignment: .center, spacing: 14) {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.10), lineWidth: 7)
                        Circle()
                            .trim(from: 0, to: CGFloat(monitor.hasBatteryInfo ? max(0.02, monitor.batteryLevel) : 0))
                            .stroke(batteryRingColor, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 1) {
                            if monitor.hasBatteryInfo {
                                Text("\(monitor.batteryPercent)%")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundColor(.white)
                            } else {
                                Image(systemName: "gamecontroller.fill")
                                    .foregroundColor(mintColor)
                            }
                        }
                    }
                    .frame(width: 64, height: 64)

                    VStack(alignment: .leading, spacing: 5) {
                        Text(monitor.vendorName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                            .lineLimit(2)

                        HStack(spacing: 6) {
                            HStack(spacing: 4) {
                                Circle().fill(mintColor).frame(width: 6, height: 6)
                                Text(MacCopy.isKorean ? "연결됨" : "Connected")
                                    .font(.caption2.weight(.semibold))
                            }
                            .foregroundColor(mintColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(mintColor.opacity(0.16), in: Capsule())

                            if monitor.isCharging {
                                Label(MacCopy.isKorean ? "충전 중" : "Charging", systemImage: "bolt.fill")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundColor(mintColor)
                            }
                        }

                        if !monitor.hasBatteryInfo {
                            Text(MacCopy.isKorean ? "배터리 정보를 제공하지 않는 컨트롤러예요." : "Battery info not available for this controller.")
                                .font(.caption2)
                                .foregroundColor(mutedColor)
                        }
                    }
                    Spacer(minLength: 0)
                }
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "gamecontroller")
                        .font(.system(size: 28, weight: .medium))
                        .foregroundColor(mutedColor)
                    Text(MacCopy.isKorean ? "연결된 컨트롤러 없음" : "No Controller Connected")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                    Text(MacCopy.isKorean
                         ? "DualSense · Xbox 컨트롤러를 블루투스 또는 USB로 연결하면 우측 상단으로 바로 알려 드려요."
                         : "Connect a DualSense or Xbox controller over Bluetooth or USB to get instant alerts.")
                        .font(.caption)
                        .foregroundColor(mutedColor)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Button {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.BluetoothSettings") {
                            NSWorkspace.shared.open(url)
                        }
                    } label: {
                        Text(MacCopy.isKorean ? "Bluetooth 설정 열기" : "Open Bluetooth Settings")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(Color(red: 0.04, green: 0.22, blue: 0.18))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(mintColor, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
            }
        }
        .padding(14)
        .background(cardColor, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }

    private var testerLaunchButton: some View {
        Button {
            openWindow(id: "tester")
            NSApp.activate(ignoringOtherApps: true)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "slider.horizontal.3")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(mintColor)
                    .frame(width: 28, height: 28)
                    .background(mintColor.opacity(0.16), in: RoundedRectangle(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 2) {
                    Text(MacCopy.isKorean ? "컨트롤러 테스터 열기" : "Open Controller Tester")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                    Text(MacCopy.isKorean ? "버튼 · 스틱 드리프트 · 트리거 · 터치패드 점검" : "Test buttons, stick drift, triggers & touchpad")
                        .font(.caption2)
                        .foregroundColor(mutedColor)
                }
                Spacer()
                Image(systemName: "arrow.up.forward.square")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(mutedColor)
            }
            .padding(12)
            .background(cardColor, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(mintColor.opacity(0.28), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var overlayControlCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: overlay.isVisible ? "macwindow.on.rectangle" : "rectangle.on.rectangle")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(mintColor)
                    .frame(width: 28, height: 28)
                    .background(mintColor.opacity(0.16), in: RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(MacCopy.isKorean ? "테스터 오버레이" : "Tester Overlay")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                        if !store.isProActive {
                            Text("PRO")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(Color(red: 0.04, green: 0.22, blue: 0.18))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(mintColor, in: Capsule())
                        }
                        if overlay.isVisible && overlay.isClickThrough {
                            Text(MacCopy.isKorean ? "잠금" : "Locked")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.orange)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.16), in: Capsule())
                        }
                    }
                    Text(MacCopy.isKorean ? "게임·전체 화면 위 반투명 HUD" : "Always-on-top translucent HUD")
                        .font(.caption2)
                        .foregroundColor(mutedColor)
                }

                Spacer()

                Toggle("", isOn: Binding(
                    get: { overlay.isVisible },
                    set: { visible in
                        if visible && !store.isProActive {
                            MacPaywallWindow.show()
                        } else {
                            overlay.setVisible(visible)
                        }
                    }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .tint(mintColor)
            }

            if store.isProActive && overlay.isVisible {
                Divider().overlay(Color.white.opacity(0.08))

                // 배경 투명도 슬라이더 (0% ~ 100%)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(MacCopy.isKorean ? "배경 투명도" : "Background Opacity")
                            .font(.caption2.weight(.medium))
                            .foregroundColor(mutedColor)
                        Spacer()
                        Text("\(overlay.opacityPercent)%")
                            .font(.caption2.weight(.semibold))
                            .monospacedDigit()
                            .foregroundColor(.white)
                    }
                    HStack(spacing: 6) {
                        Button {
                            overlay.backgroundOpacity = 0.0
                        } label: {
                            Text("0%")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(overlay.opacityPercent == 0 ? Color(red: 0.04, green: 0.22, blue: 0.18) : mutedColor)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(overlay.opacityPercent == 0 ? mintColor : Color.white.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Slider(value: $overlay.backgroundOpacity, in: 0.0...1.0)
                            .controlSize(.small)
                            .tint(mintColor)

                        Button {
                            overlay.backgroundOpacity = 1.0
                        } label: {
                            Text("100%")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(overlay.opacityPercent == 100 ? Color(red: 0.04, green: 0.22, blue: 0.18) : mutedColor)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(overlay.opacityPercent == 100 ? mintColor : Color.white.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                // 크기 프리셋 (S / M / L) + 위치 초기화
                HStack(spacing: 6) {
                    Text(MacCopy.isKorean ? "크기" : "Size")
                        .font(.caption2.weight(.medium))
                        .foregroundColor(mutedColor)
                    Spacer()
                    ForEach(MacOverlaySizePreset.allCases) { preset in
                        let selected = overlay.sizePreset == preset
                        Button {
                            overlay.sizePreset = preset
                        } label: {
                            Text(preset.shortLabel)
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(selected ? Color(red: 0.04, green: 0.22, blue: 0.18) : mutedColor)
                                .frame(width: 26, height: 20)
                                .background(selected ? mintColor : Color.white.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        overlay.resetPosition()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(mutedColor)
                            .frame(width: 22, height: 20)
                            .background(Color.white.opacity(0.08), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .help(MacCopy.isKorean ? "오버레이 위치 초기화" : "Reset overlay position")
                }

                // 클릭 투과 (Click-through) 토글 — 잠금 해제 안전장치
                Toggle(isOn: $overlay.isClickThrough) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(MacCopy.isKorean ? "클릭 투과 (위치 잠금)" : "Click-through (Lock)")
                            .font(.caption)
                            .foregroundColor(.white)
                        Text(MacCopy.isKorean
                             ? "켜면 오버레이 아래 창을 그대로 클릭할 수 있어요."
                             : "Clicks pass straight through to apps underneath.")
                            .font(.system(size: 10))
                            .foregroundColor(mutedColor)
                    }
                }
                .toggleStyle(.switch)
                .controlSize(.small)
                .tint(overlay.isClickThrough ? .orange : mintColor)
            }
        }
        .padding(12)
        .background(cardColor, in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(overlay.isVisible ? mintColor.opacity(0.32) : Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var notificationCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Label(MacCopy.isKorean ? "알림 설정" : "Notifications", systemImage: "bell.badge.fill")
                    .font(.caption.weight(.bold))
                    .foregroundColor(mintColor)
                Spacer()
                Button {
                    notifications.sendTestNotification()
                } label: {
                    Text(MacCopy.isKorean ? "알림 테스트" : "Test Alert")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(mintColor)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(mintColor.opacity(0.16), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            if !hidePermissionBanner && notifications.authorizationStatus == .notDetermined {
                HStack(spacing: 8) {
                    Image(systemName: "bell.badge")
                        .foregroundColor(mintColor)
                    Text(MacCopy.isKorean ? "우측 상단 알림을 받으려면 권한을 허용해 주세요." : "Allow notifications to receive alerts.")
                        .font(.caption2)
                        .foregroundColor(.white)
                    Spacer()
                    Button(MacCopy.isKorean ? "허용" : "Allow") {
                        Task { await notifications.requestAuthorization() }
                    }
                    .font(.caption2.weight(.bold))
                    .buttonStyle(.plain)
                    .foregroundColor(Color(red: 0.04, green: 0.22, blue: 0.18))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(mintColor, in: Capsule())
                }
                .padding(8)
                .background(mintColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))
            } else if !hidePermissionBanner && notifications.authorizationStatus == .denied {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text(MacCopy.isKorean ? "macOS 알림 권한이 꺼져 있어요." : "Notifications are disabled in System Settings.")
                        .font(.caption2)
                        .foregroundColor(.orange)
                    Spacer()
                    Button(MacCopy.isKorean ? "설정 열기" : "Settings") {
                        notifications.openSystemNotificationSettings()
                    }
                    .font(.caption2.weight(.semibold))
                    .buttonStyle(.plain)
                    .foregroundColor(.white)
                }
                .padding(8)
                .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))
            }

            if let note = notifications.lastStatusNote {
                Text(note)
                    .font(.caption2)
                    .foregroundColor(mutedColor)
            }

            Toggle(isOn: $monitor.notifyOnConnect) {
                Text(MacCopy.isKorean ? "컨트롤러 연결 시 알림" : "Notify on controller connect")
                    .font(.caption)
                    .foregroundColor(.white)
            }
            .toggleStyle(.switch)
            .controlSize(.small)

            Toggle(isOn: $monitor.notifyOnLowBattery) {
                Text(MacCopy.isKorean ? "저전력 충전 알림" : "Low-battery charge alert")
                    .font(.caption)
                    .foregroundColor(.white)
            }
            .toggleStyle(.switch)
            .controlSize(.small)

            if monitor.notifyOnLowBattery {
                HStack(spacing: 6) {
                    Text(MacCopy.isKorean ? "기준" : "Below")
                        .font(.caption2)
                        .foregroundColor(mutedColor)
                    Spacer()
                    ForEach([10, 20, 30, 50], id: \.self) { option in
                        let selected = monitor.batteryThreshold == option
                        Button {
                            monitor.batteryThreshold = option
                        } label: {
                            Text("\(option)%")
                                .font(.caption2.weight(.semibold))
                                .monospacedDigit()
                                .foregroundColor(selected ? Color(red: 0.04, green: 0.22, blue: 0.18) : mutedColor)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(selected ? mintColor : Color.white.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Toggle(isOn: $monitor.notifyOnDisconnect) {
                Text(MacCopy.isKorean ? "연결 해제 시 알림" : "Notify on disconnect")
                    .font(.caption)
                    .foregroundColor(.white)
            }
            .toggleStyle(.switch)
            .controlSize(.small)

            Divider().overlay(Color.white.opacity(0.08))

            Toggle(isOn: Binding(
                get: { monitor.launchAtLogin },
                set: { monitor.setLaunchAtLogin($0) }
            )) {
                Text(MacCopy.isKorean ? "로그인 시 자동 실행" : "Launch at login")
                    .font(.caption)
                    .foregroundColor(.white)
            }
            .toggleStyle(.switch)
            .controlSize(.small)
        }
        .padding(14)
        .background(cardColor, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }

    private var proRow: some View {
        HStack(spacing: 8) {
            if store.isProActive {
                Label(MacCopy.isKorean ? "Pro 이용 중" : "Pro active", systemImage: "checkmark.seal.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(mintColor)
                Spacer()
            } else {
                Button {
                    MacPaywallWindow.show()
                } label: {
                    Text(MacCopy.isKorean ? "Pro 업그레이드" : "Upgrade to Pro")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(Color(red: 0.04, green: 0.22, blue: 0.18))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(mintColor, in: Capsule())
                }
                .buttonStyle(.plain)
                Spacer()
                Button {
                    // 팝오버가 닫혀도 결과가 보이도록 페이월 창에서 복원한다.
                    MacPaywallWindow.show()
                    Task { await store.restore() }
                } label: {
                    Text(MacCopy.isKorean ? "구매 복원" : "Restore Purchases")
                        .font(.caption.weight(.medium))
                        .foregroundColor(mutedColor)
                }
                .buttonStyle(.plain)
                .disabled(store.isBusy)
            }
        }
        .padding(12)
        .background(cardColor, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }

    private var footerRow: some View {
        HStack {
            Text("v\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")
                .font(.caption2)
                .foregroundColor(mutedColor.opacity(0.75))
            Spacer()
            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Text(MacCopy.isKorean ? "종료" : "Quit")
                    .font(.caption.weight(.medium))
                    .foregroundColor(mutedColor)
            }
            .buttonStyle(.plain)
            .keyboardShortcut("q")
        }
        .padding(.horizontal, 4)
    }

    private var batteryRingColor: Color {
        if monitor.isCharging { return mintColor }
        if monitor.batteryPercent <= monitor.batteryThreshold { return .orange }
        return mintColor
    }
}
