import AppKit
import StoreKit
import SwiftUI

// macOS Pro 페이월. 메뉴 막대 팝오버와 독립된 창이라 결제 시트가 함께 사라지지 않는다.

@MainActor
enum MacPaywallWindow {
    private static var window: NSWindow?

    static func show() {
        if window?.isVisible != true {
            MacStoreManager.shared.statusMessage = nil
            let hosting = NSHostingController(rootView: MacPaywallView())
            let newWindow = NSWindow(contentViewController: hosting)
            newWindow.title = MacCopy.isKorean ? "아차 충전 ! Pro" : "Ah Charge! Pro"
            newWindow.styleMask = [.titled, .closable]
            newWindow.appearance = NSAppearance(named: .darkAqua)
            newWindow.isReleasedWhenClosed = false
            newWindow.center()
            window = newWindow
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    static func close() {
        window?.close()
    }
}

struct MacPaywallView: View {
    @ObservedObject private var store = MacStoreManager.shared
    /// 카드 순서·배지·문구는 PaywallConfig(앱 기본값 또는 원격 JSON)를 따른다.
    private let layout = MacStoreManager.shared.paywallConfig.current.mac
    private var language: String { MacCopy.isKorean ? "ko" : "en" }

    var body: some View {
        VStack(spacing: 16) {
            header
            MacPaywallPreview()

            if store.isProActive {
                activeState
            } else {
                productCards
                if let hint = layout.hint {
                    Text(hint.resolved(language: language))
                        .font(.caption)
                        .foregroundColor(AppTheme.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if let message = store.statusMessage {
                Text(message)
                    .font(.caption.weight(.medium))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            footer
        }
        .padding(22)
        .frame(width: 440)
        .background(AppTheme.background)
        .preferredColorScheme(.dark)
        .task {
            await store.loadProducts()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(MacCopy.isKorean ? "게임 위에 띄우는 테스터 오버레이" : "A tester overlay on top of your game")
                .font(.title3.weight(.bold))
                .foregroundColor(.white)
            benefit("circle.lefthalf.filled", MacCopy.isKorean ? "배경 투명도 0~100% 조절" : "Background opacity from 0% to 100%")
            benefit("cursorarrow.rays", MacCopy.isKorean ? "클릭 투과로 게임 조작 방해 없음" : "Click-through so it never blocks your game")
            benefit("macwindow.on.rectangle", MacCopy.isKorean ? "전체 화면 위에도 항상 표시" : "Stays visible over full-screen apps")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func benefit(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .foregroundColor(AppTheme.mint)
                .frame(width: 18)
            Text(text)
                .foregroundColor(.white)
        }
        .font(.callout)
    }

    @ViewBuilder
    private var productCards: some View {
        if store.products.isEmpty {
            VStack(spacing: 8) {
                if store.isLoadingProducts {
                    ProgressView().controlSize(.small)
                } else {
                    Text(MacCopy.isKorean ? "상품 정보를 불러오지 못했어요." : "Couldn't load products.")
                        .font(.callout)
                        .foregroundColor(AppTheme.muted)
                    Button(MacCopy.isKorean ? "다시 시도" : "Try Again") {
                        Task { await store.loadProducts() }
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 90)
        } else {
            HStack(alignment: .top, spacing: 12) {
                // StoreKit에 없는 상품(ASC 미등록)의 카드는 빠진다.
                ForEach(layout.cards, id: \.product) { item in
                    if let product = store.product(item.product) {
                        card(product,
                             title: item.title.resolved(language: language),
                             detail: item.details.map { $0.resolved(language: language) }.joined(separator: "\n"),
                             badge: item.badge?.resolved(language: language),
                             discount: item.discount.flatMap { discountText(for: product, discount: $0) })
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// 개별 구매 합계는 기기별 전용가가 같다는 정책 전제로 기준 상품 가격 × multiplier로 계산한다.
    private func discountText(for bundle: Product, discount: PaywallConfig.Discount) -> String? {
        guard let base = store.product(discount.base), discount.multiplier > 1, bundle.price > base.price else { return nil }
        let separate = base.price * Decimal(discount.multiplier)
        guard separate > 0, bundle.price < separate else { return nil }
        let ratio = NSDecimalNumber(decimal: (separate - bundle.price) / separate).doubleValue
        let percent = Int(ratio * 100)
        guard percent > 0 else { return nil }
        return MacCopy.isKorean
            ? "개별 구매 합계 대비 \(percent)% 할인"
            : "Save \(percent)% vs. buying separately"
    }

    private func card(_ product: Product, title: String, detail: String, badge: String?, discount: String?) -> some View {
        let recommended = badge != nil
        return VStack(spacing: 8) {
            Text(badge ?? " ")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(TesterPalette.onMint)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(recommended ? AppTheme.mint : .clear, in: Capsule())
            Text(title)
                .font(.headline)
                .foregroundColor(.white)
            Text(detail)
                .font(.caption)
                .foregroundColor(AppTheme.muted)
            Text(product.displayPrice)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            if let discount {
                Text(discount)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(AppTheme.mint)
                    .multilineTextAlignment(.center)
            }
            Spacer(minLength: 0)
            Button {
                Task { await store.purchase(product) }
            } label: {
                Text(MacCopy.isKorean ? "평생 이용 구매" : "Buy once")
                    .font(.callout.weight(.semibold))
                    .foregroundColor(recommended ? TesterPalette.onMint : .white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(recommended ? AppTheme.mint : AppTheme.border, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(store.isBusy)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(recommended ? AppTheme.mint : AppTheme.border, lineWidth: recommended ? 1.5 : 1)
        )
    }

    private var activeState: some View {
        VStack(spacing: 10) {
            Label(MacCopy.isKorean ? "Pro 이용 중" : "Pro active", systemImage: "checkmark.seal.fill")
                .font(.headline)
                .foregroundColor(AppTheme.mint)
            Text(MacCopy.isKorean
                 ? "메뉴 막대에서 테스터 오버레이를 켜 보세요."
                 : "Turn on the tester overlay from the menu bar.")
                .font(.callout)
                .foregroundColor(AppTheme.muted)
            Button(MacCopy.isKorean ? "닫기" : "Close") {
                MacPaywallWindow.close()
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 14) {
            Button(MacCopy.isKorean ? "구매 복원" : "Restore Purchases") {
                Task { await store.restore() }
            }
            .buttonStyle(.link)
            .disabled(store.isBusy)
            if store.isBusy {
                ProgressView().controlSize(.small)
            }
            Spacer()
            Link(MacCopy.isKorean ? "이용약관" : "Terms", destination: URL(string: "https://dy-solution.kr/terms.html")!)
            Link(MacCopy.isKorean ? "개인정보처리방침" : "Privacy Policy", destination: URL(string: "https://dy-solution.kr/privacy.html#acha-charge")!)
        }
        .font(.caption)
        .tint(AppTheme.mint)
    }
}

/// 게임 화면 위 반투명 오버레이를 줄여 보여 주는 정적 미리보기
private struct MacPaywallPreview: View {
    @StateObject private var model = MacTesterModel(connectsToManager: false)

    var body: some View {
        let scale: CGFloat = 0.42
        let extent: CGFloat = 250

        ZStack {
            LinearGradient(colors: [Color.indigo, Color.teal, Color.orange],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            MacControllerDiagramView(model: model, scale: scale, extent: extent)
                .frame(width: TesterLayout.width * scale, height: extent * scale, alignment: .topLeading)
                .padding(.vertical, 6)
                .background(AppTheme.background.opacity(0.5), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 132)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
