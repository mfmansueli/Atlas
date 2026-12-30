//
//  DebugPromotedPurchasesServices.swift
//  Atlas
//

#if DEBUG
import Foundation

/// `PromotedPurchasesServices` for DEBUG scenes: Lumen's sample promoted
/// purchases, or `error`. Never contacts App Store Connect.
@MainActor
struct DebugPromotedPurchasesServices: PromotedPurchasesServices {
    /// What Lumen has; other apps have none.
    var lumen = PromotedPurchasesContent()
    /// Of purchases that aren't promoted: Annual's texts, no picture yet.
    var otherVersions = [PromotedPurchasesSampleData.annual.key: [PromotedPurchasesSampleData.draftOfAnnual]]
    var error: AppStoreConnectError?
    /// How long the read takes; long enough keeps the skeleton up.
    var delay: Duration?
    /// The state a scene opens in.
    var launch = PromotedPurchasesDebugLaunch()

    func content(for app: StoreApp) async throws -> PromotedPurchasesContent {
        if let delay { try await Task.sleep(for: delay) }
        if let error { throw error }
        return app.id == DebugFixtures.AppID.lumen ? lumen : PromotedPurchasesContent()
    }

    func versions(of owners: [PromotedPurchaseOwner]) async throws -> [String: [PurchaseVersion]] {
        if let error { throw error }
        let keys = Set(owners.map(\.key))
        return lumen.versions.merging(otherVersions) { own, _ in own }.filter { keys.contains($0.key) }
    }
}
#endif
