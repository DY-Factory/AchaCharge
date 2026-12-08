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

    /// 상품 ID 규칙(`pro.all.*`·`pro.ios.*`·`pro.mac.*`) 이전에 만든, 모든 기기를 여는 상품.
    var legacyAllDevices: Set<String> { Set(subscriptions + [lifetime]) }

    /// iOS에서 Pro를 여는 상품인지. Mac 전용(`pro.mac.*`)은 열지 않는다.
    func unlocksIOS(_ productID: String) -> Bool {
        ProductScope.unlocks(productID, on: .ios, legacyAllDevices: legacyAllDevices)
    }
}
