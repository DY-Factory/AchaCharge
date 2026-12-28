import AppKit
import StoreKit

// macOS Pro 권한과 구매. 정책 정본: docs/free-pro-boundary.md

/// ProductIDs.plist 디코딩 (macOS 타깃 전용)
private struct MacProductIdentifiers: Decodable {
    let lifetime: String
    let subscriptions: [String]

    /// 상품 ID 규칙(`pro.all.*`·`pro.ios.*`·`pro.mac.*`) 이전에 만든, 모든 기기를 여는 상품.
    var legacyAllDevices: Set<String> { Set(subscriptions + [lifetime]) }

    static func load() -> MacProductIdentifiers? {
        guard let url = Bundle.main.url(forResource: "ProductIDs", withExtension: "plist"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? PropertyListDecoder().decode(MacProductIdentifiers.self, from: data)
    }
}

@MainActor
final class MacStoreManager: ObservableObject {
    static let shared = MacStoreManager()

    enum PurchaseOutcome {
        case success, cancelled, pending
        case failed(String)
    }

    enum RestoreOutcome {
        case restored, nothingToRestore, cancelled
        case failed(String)
    }

    @Published private(set) var isProActive: Bool
    @Published private(set) var products: [Product] = []
    @Published private(set) var isLoadingProducts = false
    @Published private(set) var isBusy = false
    /// 페이월에 보여 줄 마지막 구매·복원 결과 안내
    @Published var statusMessage: String?

    private let identifiers = MacProductIdentifiers.load()
    /// 결제 화면 카드 구성. 앱 기본값 위에 원격 설정을 덮어쓴다.
    let paywallConfig: PaywallConfigStore
    private var updatesTask: Task<Void, Never>?
    private var refreshGeneration = 0

    func product(_ id: String) -> Product? { products.first { $0.id == id } }

    private var isForcedPro: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "ACMacPro")
        #else
        return false
        #endif
    }

    private init() {
        paywallConfig = PaywallConfigStore(legacyAllDevices: identifiers?.legacyAllDevices ?? [])
        isProActive = false
        isProActive = isForcedPro
    }

    /// 앱 시작 시 한 번 호출한다. 반환 시점에는 권한 확인이 끝나 있다.
    func start() async {
        Task { await paywallConfig.refresh() }
        if updatesTask == nil {
            updatesTask = Task { [weak self] in
                for await result in Transaction.updates {
                    if case .verified(let transaction) = result {
                        await transaction.finish()
                    }
                    await self?.refreshEntitlements()
                }
            }
        }
        await refreshEntitlements()
    }

    func refreshEntitlements() async {
        refreshGeneration += 1
        let generation = refreshGeneration

        // iPhone·iPad 전용 상품(`pro.ios.*`)은 macOS Pro를 열지 않는다.
        let legacy = identifiers?.legacyAllDevices ?? []
        var active = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  transaction.revocationDate == nil,
                  ProductScope.unlocks(transaction.productID, on: .mac, legacyAllDevices: legacy) else { continue }
            active = true
        }

        // 더 늦게 시작한 갱신이 있으면 그 결과를 따른다.
        guard generation == refreshGeneration else { return }
        let newValue = active || isForcedPro
        if isProActive != newValue {
            isProActive = newValue
        }
    }

    func loadProducts() async {
        guard !isLoadingProducts else { return }
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        // ASC에 없는 상품은 결과에서 빠진다. 있는 카드만 보여 준다.
        let cards = paywallConfig.current.mac.cards
        let ids = Set(cards.map(\.product) + cards.compactMap(\.discount?.base))
        if let loaded = try? await Product.products(for: ids) {
            products = loaded
        }
    }

    @discardableResult
    func purchase(_ product: Product) async -> PurchaseOutcome {
        guard !isBusy else { return .cancelled }
        isBusy = true
        defer { isBusy = false }
        statusMessage = nil
        NSApp.activate(ignoringOtherApps: true)

        let outcome: PurchaseOutcome
        do {
            switch try await product.purchase() {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    await refreshEntitlements()
                    outcome = .success
                case .unverified(_, let error):
                    outcome = .failed(error.localizedDescription)
                }
            case .userCancelled:
                outcome = .cancelled
            case .pending:
                outcome = .pending
            @unknown default:
                outcome = .cancelled
            }
        } catch StoreKitError.userCancelled {
            outcome = .cancelled
        } catch {
            outcome = .failed(error.localizedDescription)
        }

        switch outcome {
        case .success, .cancelled:
            break
        case .pending:
            statusMessage = MacCopy.isKorean
                ? "승인 대기 중이에요. 승인되면 자동으로 열려요."
                : "Waiting for approval. Pro unlocks automatically once approved."
        case .failed(let reason):
            statusMessage = (MacCopy.isKorean ? "구매하지 못했어요. " : "Purchase failed. ") + reason
        }
        return outcome
    }

    @discardableResult
    func restore() async -> RestoreOutcome {
        guard !isBusy else { return .cancelled }
        isBusy = true
        defer { isBusy = false }
        statusMessage = nil
        NSApp.activate(ignoringOtherApps: true)

        do {
            try await AppStore.sync()
        } catch StoreKitError.userCancelled {
            return .cancelled
        } catch {
            statusMessage = (MacCopy.isKorean ? "복원하지 못했어요. " : "Restore failed. ") + error.localizedDescription
            return .failed(error.localizedDescription)
        }
        await refreshEntitlements()

        if isProActive {
            statusMessage = MacCopy.isKorean ? "구매를 복원했어요." : "Purchases restored."
            return .restored
        }
        statusMessage = MacCopy.isKorean
            ? "Mac에서 쓸 수 있는 구매 내역이 없어요."
            : "No purchases that unlock Pro on Mac were found."
        return .nothingToRestore
    }
}
