import UIKit
import SwiftUI
import ControllerKit
import GameController

final class SettingViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(named: "AppBackground")
        let content = SettingsContent(
            showPro: { [weak self] source in self?.showPro(source: source) },
            restore: { [weak self] in self?.restore() },
            showInfo: { [weak self] in self?.showInfo() },
            contact: { [weak self] in self?.contact() },
            debugRefund: { [weak self] in self?.debugRefund() }
        )
        let host = UIHostingController(rootView: content)
        host.view.backgroundColor = UIColor(named: "AppBackground")
        addChild(host)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        host.didMove(toParent: self)
    }

    private func showPro(source: ExperimentAnalytics.Source) {
        guard !StoreKitManager.shared.isSubscribed else {
            showMessage("Already Pro".localized)
            return
        }
        IAPOnboardingViewController.present(from: self, source: source)
    }

    private func restore() {
        Task { @MainActor in
            do {
                try await StoreKitManager.shared.restoreSubscription()
                showMessage((StoreKitManager.shared.isSubscribed ? "Purchases restored" : "No purchases to restore").localized)
            } catch {
                showMessage(error.localizedDescription)
            }
        }
    }

    private func debugRefund() {
        #if DEBUG
        guard let scene = view.window?.windowScene else { return }
        Task { @MainActor in
            showMessage(await StoreKitManager.shared.debugRequestRefund(in: scene))
        }
        #endif
    }

    private func contact() {
        let device = UIDevice.current
        var model = utsname()
        uname(&model)
        let machine = withUnsafeBytes(of: &model.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        var lines = ["App: \(Bundle.main.versionString) (\(build))", "OS: \(device.systemName) \(device.systemVersion)", "Device: \(machine)"]
        if let controller = GCController.current ?? GCController.controllers().first {
            lines.append("Controller: \(controller.vendorName ?? "-") / \(controller.productCategory)")
            // 표시값이 아니라 시스템이 준 원래 값을 적는다. 100% 고정 같은 문의의 원인을 가르는 값이다.
            let battery = controller.battery.map { "\($0.batteryLevel), state \($0.batteryState.rawValue)" }
            lines.append("Battery: \(battery ?? "nil")")
        } else {
            lines.append("Controller: none")
        }
        let body = "\("Contact Mail Prompt".localized)\n\n\n\n---\n\("Contact Mail Diagnostics".localized)\n" + lines.joined(separator: "\n")
        guard let url = SupportMail.url(subject: "[\("Controllers".localized)] \("Contact Us".localized)", body: body) else { return }
        UIApplication.shared.open(url) { [weak self] opened in
            if !opened { self?.showContactAddress() }
        }
    }

    /// 메일 앱이 없으면 주소를 보여 주고 복사할 수 있게 한다.
    private func showContactAddress() {
        let alert = UIAlertController(title: SupportMail.address, message: "Contact Mail Unavailable".localized, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Copy Email".localized, style: .default) { _ in UIPasteboard.general.string = SupportMail.address })
        alert.addAction(UIAlertAction(title: "Ok!".localized, style: .cancel))
        present(alert, animated: true)
    }

    private func showMessage(_ text: String) {
        let alert = UIAlertController(title: nil, message: text, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Ok!".localized, style: .default))
        present(alert, animated: true)
    }

    private func showInfo() {
        let controller = UIHostingController(rootView: InfoView(isPresented: { [weak self] in self?.dismiss(animated: true) }))
        controller.modalPresentationStyle = .pageSheet
        present(controller, animated: true)
    }
}

private struct SettingsContent: View {
    let showPro: (ExperimentAnalytics.Source) -> Void
    @State private var analyticsAllowed = ExperimentAnalytics.shared.enabled
    let restore: () -> Void
    let showInfo: () -> Void
    let contact: () -> Void
    let debugRefund: () -> Void
    @AppStorage(StringKey.BATTERY_NOTIFICATION_THRESHOLD, store: UserDefaults.shared) private var threshold = 20
    @AppStorage(StringKey.CONTROLLER_CONNECTED, store: UserDefaults.shared) private var isConnected = false
    @AppStorage(StringKey.IS_SUBSCRIBED) private var subscribed = false
    @ObservedObject private var liveActivity = LiveActivityManager.shared
    @State private var showsThreshold = false
    @State private var liveActivityAlertMessage: String?
    @State private var now = Date()
    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    private var displayThreshold: Int { threshold == 0 ? 20 : threshold }
    private var passActive: Bool { (RewardedPassManager.passExpirationDate ?? .distantPast) > now }
    private var hasProAccess: Bool { subscribed || passActive }
    private var accessText: String {
        if subscribed { return "Pro Active".localized }
        if passActive, let expiry = RewardedPassManager.passExpirationDate {
            return "Pro Pass Active %@".localized(with: [expiry.formatted(date: .omitted, time: .shortened)])
        }
        return "Free Plan".localized
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                Text("Setting".localized).font(.largeTitle.bold())
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: "crown.fill").font(.title2).foregroundColor(.accentColor)
                            .frame(width: 52, height: 52)
                            .background(AppTheme.mint.opacity(0.18), in: RoundedRectangle(cornerRadius: 16))
                        VStack(alignment: .leading, spacing: 7) {
                            Text("App Pro".localized).font(.title3.bold())
                            Text(accessText).font(.caption.weight(.semibold)).foregroundColor(.accentColor)
                        }
                    }
                    Text("Pro Summary".localized).font(.subheadline).foregroundColor(AppTheme.muted)
                    Button(action: { showPro(.settings) }) {
                        HStack {
                            Spacer()
                            Text((subscribed ? "Pro Active" : "Explore Pro").localized).font(.headline)
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption.bold())
                        }
                        .padding(16).foregroundColor(Color(red: 0.04, green: 0.22, blue: 0.18))
                        .background(AppTheme.mint, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .accessibilityIdentifier("settings.pro")

                    if !subscribed {
                        Button {
                            RewardedPassManager.shared.presentRewardedAdFlow()
                        } label: {
                            HStack(spacing: 8) {
                                Spacer()
                                Image(systemName: "play.rectangle.fill").font(.subheadline.weight(.semibold))
                                if passActive, let expiry = RewardedPassManager.passExpirationDate {
                                    Text("Pro Pass Active %@".localized(with: [expiry.formatted(date: .omitted, time: .shortened)]))
                                        .font(.subheadline.weight(.semibold))
                                } else {
                                    Text("Watch Ad Pro Pass %@".localized(with: [RewardedPassManager.passDurationText]))
                                        .font(.subheadline.weight(.semibold))
                                }
                                Spacer()
                            }
                            .padding(14)
                            .foregroundColor(passActive ? AppTheme.muted : .accentColor)
                            .background(AppTheme.mint.opacity(passActive ? 0.10 : 0.16), in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                        .disabled(passActive)
                        .accessibilityIdentifier("settings.rewardedPass")
                    }
                }
                .padding(20).appCard()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Charge Alerts".localized).font(.title3.bold())
                    Button { showsThreshold = true } label: {
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: "bell").font(.title3).frame(width: 36, height: 36)
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Charge Alert Threshold".localized).font(.headline)
                                    Spacer()
                                    Text("\(displayThreshold)%").font(.headline).foregroundColor(.accentColor).fixedSize()
                                    Image(systemName: "chevron.right").font(.caption).foregroundColor(AppTheme.muted)
                                }
                                Text("Charge Alert Threshold Message".localized).font(.footnote).foregroundColor(AppTheme.muted)
                            }
                        }
                        .foregroundColor(.primary).padding(20).appCard()
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings.threshold")

                    if liveActivity.isSupported {
                        liveActivityCard
                    }
                    Text("Pro Access Note".localized).font(.caption).foregroundColor(AppTheme.muted)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Purchases and Info".localized).font(.title3.bold())
                    VStack(spacing: 0) {
                        settingsRow("restorepurchase".localized, icon: "arrow.clockwise", action: restore).accessibilityIdentifier("settings.restore")
                        Divider().padding(.leading, 64)
                        settingsRow("Contact Us".localized, icon: "envelope", action: contact)
                            .accessibilityIdentifier("settings.contact")
                        Divider().padding(.leading, 64)
                        settingsRow("Rate App".localized, icon: "star", action: { ReviewPromptManager.shared.openWriteReview() })
                            .accessibilityIdentifier("settings.rate")
                        Divider().padding(.leading, 64)
                        settingsRow("App Info".localized, icon: "info.circle", value: Bundle.main.versionString, action: showInfo).accessibilityIdentifier("settings.info")
                        #if DEBUG
                        Divider().padding(.leading, 64)
                        settingsRow("[DEBUG] Sandbox 환불 요청", icon: "arrow.uturn.backward", action: debugRefund)
                            .accessibilityIdentifier("settings.debugRefund")
                        #endif
                    }
                    .appCard()
                }
                if ExperimentAnalytics.shared.available {
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle("Share Pro Interactions".localized, isOn: Binding(
                            get: { analyticsAllowed },
                            set: { allowed in
                                ExperimentAnalytics.shared.setEnabled(allowed)
                                analyticsAllowed = allowed
                            }
                        ))
                        .accessibilityIdentifier("settings.analytics")
                        Text("Share Pro Interactions Description".localized)
                            .font(.footnote).foregroundColor(AppTheme.muted).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding().appCard()
                }
                VStack(spacing: 10) {
                    Image(systemName: "gamecontroller.fill").font(.title).foregroundColor(.accentColor)
                    Text("Controllers".localized).font(.headline)
                    Text("Battery at a Glance".localized).font(.caption).foregroundColor(AppTheme.muted)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 12)
                SettingsLegalLinks()
            }
            .padding(20).frame(maxWidth: 560).frame(maxWidth: .infinity)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .confirmationDialog("Charge Alert Threshold".localized, isPresented: $showsThreshold, titleVisibility: .visible) {
            ForEach([10, 20, 30, 50], id: \.self) { option in
                Button("\(option)%" + (displayThreshold == option ? " ✓" : "")) { threshold = option }
            }
        } message: { Text("Charge Alert Threshold Message".localized) }
        .alert("Live Activity".localized, isPresented: Binding(
            get: { liveActivityAlertMessage != nil },
            set: { if !$0 { liveActivityAlertMessage = nil } }
        )) {
            Button("Ok!".localized, role: .cancel) { liveActivityAlertMessage = nil }
        } message: {
            Text(liveActivityAlertMessage ?? "")
        }
        .onReceive(timer) { now = $0 }
        .onReceive(NotificationCenter.default.publisher(for: .proPassGranted)) { _ in
            now = Date()
            liveActivity.refreshStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            now = Date()
            liveActivity.refreshStatus()
        }
    }

    private var liveActivityCard: some View {
        let canToggle = !liveActivity.areActivitiesEnabled || liveActivity.isActive || !hasProAccess || isConnected
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(.title3)
                    .foregroundColor(liveActivity.isActive ? .accentColor : .primary)
                    .frame(width: 36, height: 36)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text("Live Activity".localized).font(.headline)
                        liveActivityStatusPill
                    }
                    Text(liveActivityDescription)
                        .font(.footnote)
                        .foregroundColor(AppTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
            }

            Button(action: handleLiveActivityAction) {
                HStack(spacing: 8) {
                    Spacer()
                    Image(systemName: liveActivityButtonIcon).font(.subheadline.weight(.semibold))
                    Text(liveActivityButtonTitle).font(.subheadline.weight(.semibold))
                    Spacer()
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 14)
                .foregroundColor(liveActivityButtonForeground(canToggle: canToggle))
                .background(liveActivityButtonBackground(canToggle: canToggle), in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .disabled(!canToggle)
            .accessibilityIdentifier("settings.liveActivity.toggle")
        }
        .padding(20)
        .appCard()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("settings.liveActivity")
    }

    private var liveActivityStatusPill: some View {
        let label: String
        let dotColor: Color
        let fgColor: Color
        let bgColor: Color

        if !liveActivity.areActivitiesEnabled {
            label = "Live Activity Disabled".localized
            dotColor = .orange
            fgColor = .orange
            bgColor = Color.orange.opacity(0.14)
        } else if liveActivity.isActive {
            label = "Live Activity On".localized
            dotColor = AppTheme.mint
            fgColor = .accentColor
            bgColor = AppTheme.mint.opacity(0.18)
        } else {
            label = "Live Activity Off".localized
            dotColor = AppTheme.muted
            fgColor = AppTheme.muted
            bgColor = AppTheme.muted.opacity(0.16)
        }

        return HStack(spacing: 5) {
            Circle().fill(dotColor).frame(width: 6, height: 6)
            Text(label).font(.caption2.bold())
        }
        .foregroundColor(fgColor)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(bgColor, in: Capsule())
        .fixedSize()
    }

    private var liveActivityDescription: String {
        if !liveActivity.areActivitiesEnabled {
            return "Live Activity Disabled Desc".localized
        }
        if liveActivity.isActive {
            return "Live Activity Active Desc".localized
        }
        if !hasProAccess {
            return "Live Activity Pro Desc %@".localized(with: [RewardedPassManager.passDurationText])
        }
        if !isConnected {
            return "Live Activity Connect First".localized
        }
        return "Live Activity Inactive Desc".localized
    }

    private var liveActivityButtonTitle: String {
        if !liveActivity.areActivitiesEnabled { return "Open Settings".localized }
        if liveActivity.isActive { return "Stop Live Activity".localized }
        return "Start Live Activity".localized
    }

    private var liveActivityButtonIcon: String {
        if !liveActivity.areActivitiesEnabled { return "gearshape.fill" }
        if liveActivity.isActive { return "stop.fill" }
        return "play.fill"
    }

    private func liveActivityButtonForeground(canToggle: Bool) -> Color {
        if !canToggle { return AppTheme.muted }
        if !liveActivity.areActivitiesEnabled || liveActivity.isActive { return .primary }
        return Color(red: 0.04, green: 0.22, blue: 0.18)
    }

    private func liveActivityButtonBackground(canToggle: Bool) -> Color {
        if !canToggle { return AppTheme.muted.opacity(0.12) }
        if !liveActivity.areActivitiesEnabled || liveActivity.isActive { return AppTheme.muted.opacity(0.16) }
        return AppTheme.mint
    }

    private func handleLiveActivityAction() {
        if !liveActivity.areActivitiesEnabled {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
            return
        }
        if liveActivity.isActive {
            LiveActivityManager.shared.end()
            return
        }
        if !hasProAccess {
            showPro(.liveActivity)
            return
        }

        let result: LiveActivityManager.StartResult
        #if DEBUG
        if ScreenshotFixture.isEnabled, let mock = ScreenshotFixture.mockController {
            result = LiveActivityManager.shared.start(
                vendorName: mock.vendorName,
                batteryLevel: mock.batteryLevel,
                batteryState: mock.isCharging ? 1 : 0
            )
        } else if let info = GameControllerManager.shared.getControlelrInfo() {
            result = LiveActivityManager.shared.start(
                vendorName: info.vendorName,
                batteryLevel: info.batteryLevel,
                batteryState: info.batteryState.rawValue
            )
        } else {
            result = .failed
        }
        #else
        if let info = GameControllerManager.shared.getControlelrInfo() {
            result = LiveActivityManager.shared.start(
                vendorName: info.vendorName,
                batteryLevel: info.batteryLevel,
                batteryState: info.batteryState.rawValue
            )
        } else {
            result = .failed
        }
        #endif

        switch result {
        case .started, .alreadyActive:
            break
        case .needsPremium:
            showPro(.liveActivity)
        case .disabledInSettings:
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        case .unsupported, .failed:
            liveActivityAlertMessage = "Live Activity Failed".localized
        }
    }

    private func settingsRow(_ title: String, icon: String, value: String = "", action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.title3).frame(width: 30)
                Text(title).font(.body.weight(.medium))
                Spacer()
                Text(value).font(.subheadline).foregroundColor(AppTheme.muted)
                Image(systemName: "chevron.right").font(.caption).foregroundColor(AppTheme.muted)
            }
            .foregroundColor(.primary).padding(20).frame(minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct SettingsLegalLinks: View {
    var body: some View {
        VStack(spacing: 12) {
            Button { open("https://dy-solution.kr/privacy.html#acha-charge") } label: {
                Text("privacy Policy".localized).frame(minHeight: 44)
            }
            Button { open("https://dy-solution.kr/terms.html") } label: {
                Text("termOfUse".localized).frame(minHeight: 44)
            }
        }
        .font(.caption).foregroundColor(AppTheme.muted).frame(maxWidth: .infinity)
    }
    private func open(_ url: String) {
        UIApplication.shared.open(URL(string: url)!)
    }
}

struct SettingViewRepresentable: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> SettingViewController { SettingViewController() }
    func updateUIViewController(_ controller: SettingViewController, context: Context) {}
}
