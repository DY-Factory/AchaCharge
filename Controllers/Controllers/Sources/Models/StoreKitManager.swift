//
//  StoreKitManager.swift
//  Controllers
//
//  Created by 강동영 on 2023/08/27.
//

import Foundation
import StoreKit
#if DEBUG
import UIKit
#endif

public protocol InAppRequest: AnyObject {
    func start()
    func cancel()
}

struct ProductPrice {
    let displayPrice: String
    /// 번들 할인율 계산용.
    let price: Decimal
}

final class StoreKitManager: NSObject {
    
    static let shared: StoreKitManager = StoreKitManager()
    var isSubscribed: Bool {
        return UserDefaults.standard.bool(forKey: StringKey.IS_SUBSCRIBED)
    }
    
    private let catalog: ProductIdentifiers
    var bundleProductID: String { catalog.lifetime }
    var iosProductID: String { catalog.iosLifetime }
    /// 결제 화면 카드 구성. 앱 기본값 위에 원격 설정을 덮어쓴다.
    let paywallConfig: PaywallConfigStore
    private var transactionUpdatesTask: Task<Void, Never>?

    private var isAuthorizedForPayments: Bool {
        let result = SKPaymentQueue.canMakePayments()
        return result
    }
    
    private override init() {
        guard let url = Bundle.main.url(forResource: "ProductIDs", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let catalog = try? PropertyListDecoder().decode(ProductIdentifiers.self, from: data) else {
            preconditionFailure("Missing or invalid ProductIDs.plist")
        }
        self.catalog = catalog
        self.paywallConfig = PaywallConfigStore(legacyAllDevices: catalog.legacyAllDevices)
        super.init()
    }
}

// MARK: - Subscription Status (StoreKit 2)
// 구매는 SwiftyStoreKit(StoreKit 1)로 하고, 평생 구매·기존 구독 권한은 Apple이 서명한 현재 권한으로 판단한다.
// StoreKit 1로 산 구독도 StoreKit 2에서 그대로 조회된다.
extension StoreKitManager {
    /// 만료·환불된 구독은 currentEntitlements에 포함되지 않는다. 해지했어도 결제 기간이 남았으면 포함된다.
    func refreshSubscriptionStatus() async {
        var isActive = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, catalog.unlocksIOS(transaction.productID) {
                isActive = true
            }
        }
        UserDefaults.standard.setValue(isActive, forKey: StringKey.IS_SUBSCRIBED)
    }

    /// 갱신·환불처럼 앱 밖에서 생긴 변경을 받는다. 트랜잭션 finish는 SwiftyStoreKit이 처리한다.
    func observeTransactionUpdates() {
        transactionUpdatesTask = Task {
            for await _ in Transaction.updates {
                await refreshSubscriptionStatus()
            }
        }
    }

    @MainActor
    func restoreSubscription() async throws {
        try await AppStore.sync()
        await refreshSubscriptionStatus()
        if isSubscribed { NotificationCenter.default.post(name: .proPassGranted, object: nil) }
    }

#if DEBUG
    /// Sandbox 환불 테스트용. iOS Pro를 여는 최근 거래에 Apple 환불 요청 창을 띄운다.
    @MainActor
    func debugRequestRefund(in scene: UIWindowScene) async -> String {
        var latest: Transaction?
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, catalog.unlocksIOS(transaction.productID),
               transaction.purchaseDate > (latest?.purchaseDate ?? .distantPast) {
                latest = transaction
            }
        }
        guard let latest else { return "환불할 Pro 거래 없음" }
        do {
            let status = try await Transaction.beginRefundRequest(for: latest.id, in: scene)
            await refreshSubscriptionStatus()
            return "\(latest.productID) 환불 요청: \(status == .success ? "제출됨" : "취소됨") / Pro: \(isSubscribed)"
        } catch {
            return "\(latest.productID) 환불 요청 실패: \(error.localizedDescription)"
        }
    }
#endif

    /// 구매 화면에 표시할 평생 이용권들의 현지 가격. StoreKit에 없는 상품은 빠진다.
    func displayPrices() async -> [String: ProductPrice] {
#if DEBUG
        if let mock = ScreenshotFixture.mockPrices(iosID: iosProductID, bundleID: bundleProductID) {
            return mock
        }
#endif
        let layout = paywallConfig.current.ios
        let ids = Set(layout.cards.map(\.product) + layout.cards.compactMap(\.discount?.base))
        let products = (try? await Product.products(for: ids)) ?? []
        return Dictionary(uniqueKeysWithValues: products.map {
            ($0.id, ProductPrice(displayPrice: $0.displayPrice, price: $0.price))
        })
    }
}
