//
//  LivePromotedPurchasesServices.swift
//  Atlas
//

import Foundation

/// Promoted purchases read from App Store Connect.
struct LivePromotedPurchasesServices: PromotedPurchasesServices {
    let client: AppStoreConnectClient

    func content(for app: StoreApp) async throws -> PromotedPurchasesContent {
        try await PromotedPurchasesLoader(transport: client).content(appID: app.id)
    }

    func versions(of owners: [PromotedPurchaseOwner]) async throws -> [String: [PurchaseVersion]] {
        try await PromotedPurchasesLoader(transport: client).versions(of: owners)
    }
}
