//
//  PaywallConfig.swift
//  Controllers (iOS · macOS 공용)
//
//  결제 화면 카드 구성(순서·배지·상품·문구)과 상품 ID 규칙 권한 판정.
//  앱에 든 PaywallConfig.json이 기본값이고, 서버(dy-solution.kr)의 같은 형식 JSON이 있으면 그것을 쓴다.
//  정책 정본: docs/free-pro-boundary.md §4.4
//

import Foundation

// MARK: - 상품 ID 규칙 권한

enum StorePlatform: String, Decodable {
    case ios, mac
}

enum ProductScope {
    /// `pro.all.*`은 모든 기기, `pro.ios.*`는 iPhone·iPad, `pro.mac.*`는 Mac을 연다.
    /// 규칙 이전 상품(`pro.lifetime`, 기존 구독)은 `legacyAllDevices`로 받아 모든 기기를 연다.
    static func unlocks(_ productID: String, on platform: StorePlatform, legacyAllDevices: Set<String>) -> Bool {
        if legacyAllDevices.contains(productID) || productID.hasPrefix("pro.all.") { return true }
        switch platform {
        case .ios: return productID.hasPrefix("pro.ios.")
        case .mac: return productID.hasPrefix("pro.mac.")
        }
    }
}

// MARK: - 설정 형식

struct PaywallConfig: Decodable, Equatable {
    static let supportedSchema = 1

    let schema: Int
    let ios: Layout
    let mac: Layout

    struct Layout: Decodable, Equatable {
        let cards: [Card]
        let hint: LocalizedText?
    }

    struct Card: Decodable, Equatable {
        let product: String
        let title: LocalizedText
        let details: [LocalizedText]
        let badge: LocalizedText?
        /// 처음 선택할 카드 (iOS)
        let selected: Bool?
        let discount: Discount?
    }

    /// 이 카드 가격을 `base` 상품 가격 × `multiplier`(개별 구매 합계)와 비교해 할인율을 보여 준다.
    struct Discount: Decodable, Equatable {
        let base: String
        let multiplier: Int
    }

    /// `text`에 언어별 문구가 있으면 그것을, 없으면 앱 `Localizable.strings`의 `key`를 쓴다.
    struct LocalizedText: Decodable, Equatable {
        let key: String?
        let text: [String: String]?

        func resolved(language: String) -> String {
            if let text {
                if let value = text[language] { return value }
                if let base = language.split(separator: "-").first, let value = text[String(base)] { return value }
            }
            if let key {
                let localized = NSLocalizedString(key, tableName: "", bundle: .main, value: "\u{0}", comment: "")
                if localized != "\u{0}" { return localized }
            }
            return text?["en"] ?? key ?? ""
        }
    }

    func layout(for platform: StorePlatform) -> Layout {
        platform == .ios ? ios : mac
    }

    /// 카드가 그 플랫폼에서 권한을 여는 상품인지 확인한다. 잘못된 원격 설정이 다른 기기 상품을 팔지 못하게 한다.
    func isValid(legacyAllDevices: Set<String>) -> Bool {
        guard schema == Self.supportedSchema else { return false }
        for platform in [StorePlatform.ios, .mac] {
            let cards = layout(for: platform).cards
            guard !cards.isEmpty, Set(cards.map(\.product)).count == cards.count else { return false }
            guard cards.allSatisfy({ ProductScope.unlocks($0.product, on: platform, legacyAllDevices: legacyAllDevices) }) else {
                return false
            }
        }
        return true
    }

    static func decode(_ data: Data, legacyAllDevices: Set<String>) -> PaywallConfig? {
        guard let config = try? JSONDecoder().decode(PaywallConfig.self, from: data),
              config.isValid(legacyAllDevices: legacyAllDevices) else { return nil }
        return config
    }
}

// MARK: - 불러오기

/// 앱 시작 때 `refresh()`로 원격 설정을 받아 캐시에 두고, 다음에 여는 결제 화면부터 쓴다.
final class PaywallConfigStore {
    static let remoteURL = URL(string: "https://dy-solution.kr/config/achacharge/paywall.json")!
    private static let cacheKey = "PAYWALL_CONFIG_CACHE"

    private let legacyAllDevices: Set<String>
    private let bundled: PaywallConfig
    private let lock = NSLock()
    private var cached: PaywallConfig?

    init(legacyAllDevices: Set<String>) {
        self.legacyAllDevices = legacyAllDevices
        guard let url = Bundle.main.url(forResource: "PaywallConfig", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let config = PaywallConfig.decode(data, legacyAllDevices: legacyAllDevices) else {
            preconditionFailure("Missing or invalid PaywallConfig.json")
        }
        bundled = config
        if Self.usesRemote, let data = UserDefaults.standard.data(forKey: Self.cacheKey) {
            cached = PaywallConfig.decode(data, legacyAllDevices: legacyAllDevices)
        }
    }

    var current: PaywallConfig {
        lock.lock(); defer { lock.unlock() }
        return cached ?? bundled
    }

    /// 받은 설정이 형식에 맞지 않으면 버리고 이전 값을 유지한다.
    func refresh() async {
        guard Self.usesRemote else { return }
        var request = URLRequest(url: Self.overrideURL ?? Self.remoteURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let config = PaywallConfig.decode(data, legacyAllDevices: legacyAllDevices) else { return }
        UserDefaults.standard.set(data, forKey: Self.cacheKey)
        lock.lock(); cached = config; lock.unlock()
    }

    /// DEBUG: `-ACPaywallConfigURL <url>`로 다른 설정을 시험하고, 스크린샷 모드(`-ACScreenshot YES`)에서는 앱 기본값만 쓴다.
    private static var overrideURL: URL? {
        #if DEBUG
        return UserDefaults.standard.string(forKey: "ACPaywallConfigURL").flatMap(URL.init(string:))
        #else
        return nil
        #endif
    }

    private static var usesRemote: Bool {
        #if DEBUG
        if overrideURL != nil { return true }
        return !UserDefaults.standard.bool(forKey: "ACScreenshot")
        #else
        return true
        #endif
    }
}
