//
//  AppInformationAppAttributes.swift
//  Atlas
//

import Foundation

/// The `apps` attributes App Information reads: content rights
/// (`USES_THIRD_PARTY_CONTENT` or `DOES_NOT_USE_THIRD_PARTY_CONTENT`, nil
/// when never answered), the accessibility URL and whether people buy
/// subscriptions on the App Store itself, one each per app.
struct AppInformationAppAttributes: Decodable, Sendable {
    var contentRightsDeclaration: String?
    var accessibilityUrl: String?
    var streamlinedPurchasingEnabled: Bool?
}
