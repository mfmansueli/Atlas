//
//  SamplePromotedPurchasesServices.swift
//  Atlas
//

import Foundation

/// `PromotedPurchasesServices` for the Sample App and DEBUG scenes: Lumen's sample promoted
/// purchases, or `error`. Never contacts App Store Connect.
@MainActor
struct SamplePromotedPurchasesServices: PromotedPurchasesServices {
    /// What Lumen has; other apps have none.
    var lumen = PromotedPurchasesContent()
    /// Of purchases that aren't promoted: Annual's texts, no picture yet.
    var otherVersions = [PromotedPurchasesSampleData.annual.key: [PromotedPurchasesSampleData.draftOfAnnual]]
    var error: AppStoreConnectError?
    /// How long the read takes; long enough keeps the skeleton up.
    var delay: Duration?
    /// What was pushed in the Sample App, laid over the promotions.
    var ledger: SampleLedger?
    #if DEBUG
    /// The state a scene opens in.
    var launch = PromotedPurchasesDebugLaunch()
    #endif

    func content(for app: StoreApp) async throws -> PromotedPurchasesContent {
        if let delay { try await Task.sleep(for: delay) }
        if let error { throw error }
        guard app.id == SampleApps.AppID.lumen else { return PromotedPurchasesContent() }
        return ledger?.applying(to: lumen, appID: app.id) ?? lumen
    }

    func versions(of owners: [PromotedPurchaseOwner]) async throws -> [String: [PurchaseVersion]] {
        if let error { throw error }
        let keys = Set(owners.map(\.key))
        return lumen.versions.merging(otherVersions) { own, _ in own }.filter { keys.contains($0.key) }
    }
}
