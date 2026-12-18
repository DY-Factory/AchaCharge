import SwiftUI
import ControllerKit

struct ControllerView: View {
    @StateObject private var model = ControllerModel()
    @ObservedObject private var liveActivity = LiveActivityManager.shared
    @Environment(\.sizeCategory) private var sizeCategory
    @AppStorage(StringKey.BATTERY_NOTIFICATION_THRESHOLD, store: UserDefaults.shared) private var threshold = 20
    @AppStorage(StringKey.IS_SUBSCRIBED) private var subscribed = false
    @State private var showsThreshold = false
    @State private var liveActivityAlertMessage: String?
    @State private var now = Date()
    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    private var displayThreshold: Int { threshold == 0 ? 20 : threshold }
    private var passActive: Bool { (RewardedPassManager.passExpirationDate ?? .distantPast) > now }
    private var hasProAccess: Bool { subscribed || passActive }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 18) {
                    HStack(alignment: .center) {
                        Text("Controller".localized).font(.largeTitle.bold())
                        Spacer()
                        Button(action: {
                            model.updateControllerInfo()
                            liveActivity.refreshStatus()
                        }) {
                            Image(systemName: "arrow.clockwise")
                                .font(.title3.weight(.medium))
                                .frame(width: 48, height: 48)
                                .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 16))
                        }
                        .accessibilityLabel("Refresh".localized)
                    }
                    if model.isConnected {
                        batteryCard(diameter: min(proxy.size.width * 0.45, 178))
                        if liveActivity.isSupported {
                            liveActivityCard
                        }
                        chargeAlertsCard
                    } else {
                        ConnectionGuideView(onRefresh: model.updateControllerInfo)
                    }
                    if !hasProAccess {
                        if RewardedPassManager.canEarnPass { freeProPassCard }
                    } else if passActive && !subscribed, let expiry = RewardedPassManager.passExpirationDate {
                        activePassBanner(expiry: expiry)
                    }
                }
                .padding(20)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
        }
        .background(AppTheme.background.ignoresSafeArea())
        .confirmationDialog("Charge Alert Threshold".localized, isPresented: $showsThreshold, titleVisibility: .visible) {
            ForEach([10, 20, 30, 50], id: \.self) { option in
                Button("\(option)%" + (displayThreshold == option ? " ✓" : "")) {
                    threshold = option
                }
            }
        } message: {
            Text("Charge Alert Threshold Message".localized)
        }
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
            model.updateControllerInfo()
            liveActivity.refreshStatus()
        }
    }

    private var chargeAlertsCard: some View {
        Button { showsThreshold = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "bell").font(.title3).frame(width: 36)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Charge Alerts".localized).font(.headline)
                    Text("Alert Below %@".localized(with: ["\(displayThreshold)%"]))
                        .font(.caption).foregroundColor(AppTheme.muted)
                }
                Spacer()
                if !hasProAccess {
                    Text("Pro").font(.caption.bold()).foregroundColor(.accentColor)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(AppTheme.mint.opacity(0.16), in: Capsule())
                }
                Image(systemName: "chevron.right").font(.caption).foregroundColor(AppTheme.muted)
            }
            .foregroundColor(.primary).padding(18).appCard()
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("controller.threshold")
    }

    private var liveActivityCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(.title3)
                    .foregroundColor(liveActivity.isActive ? .accentColor : .primary)
                    .frame(width: 36)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text("Live Activity".localized).font(.headline)
                        liveActivityStatusPill
                    }
                    Text(liveActivityDescription)
                        .font(.caption)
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
                .foregroundColor(liveActivityButtonForeground)
                .background(liveActivityButtonBackground, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("controller.liveActivity.toggle")
        }
        .padding(18)
        .appCard()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("controller.liveActivity")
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
            guard RewardedPassManager.canEarnPass else { return "Live Activity Pro Only Desc".localized }
            return "Live Activity Pro Desc %@".localized(with: [RewardedPassManager.passDurationText])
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

    private var liveActivityButtonForeground: Color {
        if !liveActivity.areActivitiesEnabled || liveActivity.isActive {
            return .primary
        }
        return Color(red: 0.04, green: 0.22, blue: 0.18)
    }

    private var liveActivityButtonBackground: Color {
        if !liveActivity.areActivitiesEnabled || liveActivity.isActive {
            return AppTheme.muted.opacity(0.16)
        }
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
            model.stopLiveActivity()
            return
        }
        if !hasProAccess {
            IAPOnboardingViewController.present()
            return
        }
        let result = model.startLiveActivity()
        switch result {
        case .started, .alreadyActive:
            break
        case .needsPremium:
            IAPOnboardingViewController.present()
        case .disabledInSettings:
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        case .unsupported, .failed:
            liveActivityAlertMessage = "Live Activity Failed".localized
        }
    }

    private var freeProPassCard: some View {
        Button {
            RewardedPassManager.shared.presentRewardedAdFlow()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "play.rectangle.fill")
                    .font(.title3)
                    .foregroundColor(.accentColor)
                    .frame(width: 44, height: 44)
                    .background(AppTheme.mint.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text("Watch Ad Pro Pass %@".localized(with: [RewardedPassManager.passDurationText]))
                            .font(.subheadline.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Text("Free Pro Pass Desc".localized + " · " + RewardedPassManager.remainingPassText)
                        .font(.caption)
                        .foregroundColor(AppTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right").font(.caption).foregroundColor(AppTheme.muted)
            }
            .foregroundColor(.primary)
            .padding(18)
            .appCard()
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("controller.rewardedPass")
    }

    private func activePassBanner(expiry: Date) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "sparkles").foregroundColor(.accentColor)
            Text("Pro Pass Active %@".localized(with: [expiry.formatted(date: .omitted, time: .shortened)]))
                .font(.caption.weight(.semibold))
                .foregroundColor(.accentColor)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(AppTheme.mint.opacity(0.14), in: RoundedRectangle(cornerRadius: 16))
    }

    private func batteryCard(diameter: CGFloat) -> some View {
        VStack(spacing: 18) {
            if sizeCategory.isAccessibilityCategory {
                VStack(alignment: .leading, spacing: 12) {
                    Text(model.vendorName).font(.headline).fixedSize(horizontal: false, vertical: true)
                    ConnectionBadge(connected: true)
                }.frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(alignment: .top) {
                    Text(model.vendorName).font(.headline).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    ConnectionBadge(connected: true)
                }
            }
            ControllerIllustration().frame(height: diameter * 0.85)
            if model.hasBatteryInfo {
                ZStack {
                    ProgressBarView(progress: $model.batteryLevel, lineWidth: 11)
                    VStack(spacing: 3) {
                        Text("\(Int(model.batteryLevel * 100))%")
                            .font(.system(.largeTitle, design: .rounded).weight(.bold))
                            .monospacedDigit()
                            .lineLimit(1).minimumScaleFactor(0.45)
                            .frame(width: diameter * 0.8)
                        Text("Battery Level".localized).font(.caption).foregroundColor(AppTheme.muted)
                    }
                }
                .frame(width: diameter, height: diameter)
                .accessibilityElement(children: .combine)
                if model.isCharging {
                    Label("Charging".localized, systemImage: "bolt.fill")
                        .font(.headline).foregroundColor(.accentColor)
                }
            } else {
                Text("No Battery Info".localized).font(.headline).multilineTextAlignment(.center)
                Text("Connect Guide Support Note".localized)
                    .font(.footnote).foregroundColor(AppTheme.muted).multilineTextAlignment(.center)
            }
        }
        .padding(22).frame(maxWidth: .infinity).appCard()
    }
}
