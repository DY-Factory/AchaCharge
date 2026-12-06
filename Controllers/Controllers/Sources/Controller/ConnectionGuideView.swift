import SwiftUI

struct ConnectionGuideView: View {
    let onRefresh: () -> Void
    @ScaledMetric private var badgeSize: CGFloat = 32
    private let steps = ["Connect Guide Step 1", "Connect Guide Step 2", "Connect Guide Step 3"]
    private let titles = ["Pairing Mode", "Bluetooth Pairing", "Connection Complete"]

    var body: some View {
        VStack(spacing: 22) {
            HStack { Spacer(); ConnectionBadge(connected: false) }
            ControllerIllustration().frame(height: 155)
            Image(systemName: "antenna.radiowaves.left.and.right")
                .font(.title2).foregroundColor(.accentColor)
                .accessibilityHidden(true)
            VStack(spacing: 8) {
                Text("Connect Guide Title".localized).font(.title2.bold())
                Text("Connect Guide Subtitle".localized).font(.subheadline).foregroundColor(AppTheme.muted)
            }
            .multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 18) {
                ForEach(steps.indices, id: \.self) { index in
                    HStack(alignment: .top, spacing: 14) {
                        Text("\(index + 1)").font(.headline)
                            .foregroundColor(Color(red: 0.04, green: 0.22, blue: 0.18))
                            .frame(width: badgeSize, height: badgeSize)
                            .background(AppTheme.mint, in: Circle())
                        VStack(alignment: .leading, spacing: 5) {
                            Text(titles[index].localized).font(.subheadline.bold())
                            Text(steps[index].localized).font(.footnote).foregroundColor(AppTheme.muted)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading).appCard()
            Label("Connect Guide Waiting".localized, systemImage: "circle.fill")
                .font(.caption).foregroundColor(AppTheme.muted)
            Button(action: onRefresh) {
                Label("Refresh".localized, systemImage: "arrow.clockwise")
                    .font(.subheadline).padding(.horizontal, 24).frame(minHeight: 44)
            }
            .buttonStyle(.bordered).clipShape(Capsule())
            Text("Connect Guide Support Note".localized)
                .font(.caption).foregroundColor(AppTheme.muted).multilineTextAlignment(.center)
        }
    }
}
