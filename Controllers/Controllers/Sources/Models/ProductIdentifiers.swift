//
//  ProductIdentifiers.swift
//  Controllers
//
//  Created by 강동영 on 2023/10/05.
//

import Foundation

struct ProductIdentifiers: Decodable {
    let lifetime: String
    let iosLifetime: String
    let macLifetime: String
    let subscriptions: [String]

    /// iOS에서 Pro를 여는 상품. Mac 전용(`macLifetime`)은 포함하지 않는다.
    var iosEntitlements: [String] { subscriptions + [lifetime, iosLifetime] }
    /// iOS 구매 화면에서 판매하는 상품 (iPhone·iPad 전용, 전체 기기 번들).
    var iosPaywall: [String] { [iosLifetime, lifetime] }
}
