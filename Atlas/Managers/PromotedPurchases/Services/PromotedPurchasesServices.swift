//
//  PromotedPurchasesServices.swift
//  Atlas
//

import Foundation

/// What Pricing → Promoted reads: the app's promoted purchases, and the
/// versions of any purchase (its pictures and texts, and where App Review
/// is with them). The live one reads App Store Connect; DEBUG scenes use
/// sample data.
@MainActor
protocol PromotedPurchasesServices: Sendable {
    func content(for app: StoreApp) async throws -> PromotedPurchasesContent
    /// By `PromotedPurchaseOwner.key`.
    func versions(of owners: [PromotedPurchaseOwner]) async throws -> [String: [PurchaseVersion]]
}
