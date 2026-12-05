import UIKit
import SwiftUI

final class SettingViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(named: "AppBackground")
        let content = SettingsContent(
            showPro: { [weak self] in self?.showPro() },
            restore: { [weak self] in self?.restore() },
            showInfo: { [weak self] in self?.showInfo() }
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

    private func showPro() {
        guard !StoreKitManager.shared.isSubscribed else {
            showMessage("Already Pro".localized)
            return
        }
        let controller = IAPOnboardingViewController()
        controller.modalPresentationStyle = .overFullScreen
        present(controller, animated: true)
    }

    private func restore() {
        Task { @MainActor in
            do {
                try await StoreKitManager.shared.restoreSubscription()
                showMessage((StoreKitManager.shared.isSubscribed ? "Purchase is completed" : "No purchases to restore").localized)
            } catch {
                showMessage(error.localizedDescription)
            }
        }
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
    let showPro: () -> Void
    let restore: () -> Void
    let showInfo: () -> Void
    @AppStorage(StringKey.BATTERY_NOTIFICATION_THRESHOLD, store: UserDefaults.shared) private var threshold = 20
    @AppStorage(StringKey.IS_SUBSCRIBED) private var subscribed = false
    @State private var showsThreshold = false
    @State private var now = Date()
    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    private var passActive: Bool { (RewardedPassManager.passExpirationDate ?? .distantPast) > now }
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
                    Button(action: showPro) {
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
                                    Text("\(threshold)%").font(.headline).foregroundColor(.accentColor).fixedSize()
                                    Image(systemName: "chevron.right").font(.caption).foregroundColor(AppTheme.muted)
                                }
                                Text("Charge Alert Threshold Message".localized).font(.footnote).foregroundColor(AppTheme.muted)
                            }
                        }
                        .foregroundColor(.primary).padding(20).appCard()
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings.threshold")
                    Text("Pro Access Note".localized).font(.caption).foregroundColor(AppTheme.muted)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Purchases and Info".localized).font(.title3.bold())
                    VStack(spacing: 0) {
                        settingsRow("restorepurchase".localized, icon: "arrow.clockwise", action: restore).accessibilityIdentifier("settings.restore")
                        Divider().padding(.leading, 64)
                        settingsRow("Rate App".localized, icon: "star", action: { ReviewPromptManager.shared.openWriteReview() })
                            .accessibilityIdentifier("settings.rate")
                        Divider().padding(.leading, 64)
                        settingsRow("App Info".localized, icon: "info.circle", value: Bundle.main.versionString, action: showInfo).accessibilityIdentifier("settings.info")
                    }
                    .appCard()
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
                Button("\(option)%" + (threshold == option ? " ✓" : "")) { threshold = option }
            }
        } message: { Text("Charge Alert Threshold Message".localized) }
        .onReceive(timer) { now = $0 }
        .onReceive(NotificationCenter.default.publisher(for: .proPassGranted)) { _ in now = Date() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in now = Date() }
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
