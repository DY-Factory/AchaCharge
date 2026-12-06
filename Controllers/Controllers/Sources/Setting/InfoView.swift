import SwiftUI

struct InfoView: View {
    let isPresented: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(.appLogo).resizable().scaledToFit().frame(width: 110, height: 110)
                    .accessibilityHidden(true)
                Text(Bundle.main.displayName).font(.title2.bold()).multilineTextAlignment(.center)
                Text("v\(Bundle.main.versionString)").font(.headline).foregroundColor(AppTheme.muted)
                Button(action: isPresented) {
                    Text("Done".localized).font(.headline).frame(minWidth: 100, minHeight: 44)
                }
                .buttonStyle(.bordered)
            }
            .padding(32).frame(maxWidth: .infinity)
        }
        .background(AppTheme.background.ignoresSafeArea())
    }
}
