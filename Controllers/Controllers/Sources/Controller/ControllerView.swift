import SwiftUI
import ControllerKit

struct ControllerView: View {
    @StateObject private var model = ControllerModel()
    @Environment(\.sizeCategory) private var sizeCategory
    @State private var showsThreshold = false
    @State private var threshold = UserDefaults.shared.batteryNotificationThreshold

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 20) {
                    HStack(alignment: .center) {
                        Text("Controller".localized).font(.largeTitle.bold())
                        Spacer()
                        Button(action: model.updateControllerInfo) {
                            Image(systemName: "arrow.clockwise")
                                .font(.title3.weight(.medium))
                                .frame(width: 48, height: 48)
                                .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 16))
                        }
                        .accessibilityLabel("Refresh".localized)
                    }
                    if model.isConnected {
                        batteryCard(diameter: min(proxy.size.width * 0.48, 190))
                        Button { showsThreshold = true } label: {
                            HStack(spacing: 14) {
                                Image(systemName: "bell").font(.title3).frame(width: 36)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Charge Alerts".localized).font(.headline)
                                    Text("Alert Below %@".localized(with: ["\(threshold)%"]))
                                        .font(.caption).foregroundColor(AppTheme.muted)
                                }
                                Spacer()
                                Text("Pro").font(.caption.bold()).foregroundColor(.accentColor)
                                    .padding(.horizontal, 10).padding(.vertical, 5)
                                    .background(AppTheme.mint.opacity(0.16), in: Capsule())
                                Image(systemName: "chevron.right").font(.caption).foregroundColor(AppTheme.muted)
                            }
                            .foregroundColor(.primary).padding(20).appCard()
                        }
                        .buttonStyle(.plain)
                    } else {
                        ConnectionGuideView(onRefresh: model.updateControllerInfo)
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
                Button("\(option)%" + (threshold == option ? " ✓" : "")) {
                    UserDefaults.shared.batteryNotificationThreshold = option
                    threshold = option
                }
            }
        } message: {
            Text("Charge Alert Threshold Message".localized)
        }
        .onAppear { threshold = UserDefaults.shared.batteryNotificationThreshold }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            model.updateControllerInfo()
        }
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
