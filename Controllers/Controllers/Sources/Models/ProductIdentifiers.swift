//
//  ProductIdentifiers.swift
//  Controllers
//
//  Created by 강동영 on 2023/10/05.
//

import Foundation

struct ProductIdentifiers: Decodable {
    let lifetime: String
    let subscriptions: [String]

    var all: [String] { subscriptions + [lifetime] }
}
