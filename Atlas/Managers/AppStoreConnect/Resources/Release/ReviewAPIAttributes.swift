//
//  ReviewAPIAttributes.swift
//  Atlas
//

import Foundation

/// The fields of `ReviewAPIResource`, each only where its type has it.
struct ReviewAPIAttributes: Decodable, Hashable, Sendable {
    var state: String?
    var name: String?
    var referenceName: String?
    var versionString: String?
    var productId: String?
    var subscriptionPeriod: String?
    var inAppPurchaseType: String?
    var locale: String?
    var description: String?
    /// A subscription group's own app name.
    var customAppName: String?
    var placementType: String?
    /// A text version's number (a page version's comes as text).
    var version: Int?

    private enum CodingKeys: String, CodingKey {
        case state, name, referenceName, versionString, productId, subscriptionPeriod, inAppPurchaseType, locale, description, customAppName
        case placementType, version
    }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        func text(_ key: CodingKeys) -> String? { try? values.decodeIfPresent(String.self, forKey: key) }
        state = text(.state)
        name = text(.name)
        referenceName = text(.referenceName)
        versionString = text(.versionString)
        productId = text(.productId)
        subscriptionPeriod = text(.subscriptionPeriod)
        inAppPurchaseType = text(.inAppPurchaseType)
        locale = text(.locale)
        description = text(.description)
        customAppName = text(.customAppName)
        placementType = text(.placementType)
        version = (try? values.decodeIfPresent(Int.self, forKey: .version)) ?? text(.version).flatMap(Int.init)
    }
}
