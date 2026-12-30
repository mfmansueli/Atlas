//
//  ReviewPurchase.swift
//  Atlas
//

import Foundation

/// A subscription, an in-app purchase or a subscription group with
/// something App Review hasn't seen: new texts, or a new picture for the
/// App Store. Its versions are read the way Pricing → Promoted reads them.
struct ReviewPurchase: Hashable, Sendable {
    /// A subscription's group.
    struct Group: Hashable, Sendable {
        var id: String
        var name: String
        var history = PurchaseVersionHistory([])
        /// Apple approved one of its versions before.
        var isApproved: Bool
    }

    /// `subscription`, `inAppPurchase` or `subscriptionGroup`.
    var kind: ReviewItemKind
    var id: String
    var name: String
    var type: ReviewPurchaseType?
    /// The purchase's own state, e.g. `MISSING_METADATA`.
    var state: String?
    /// The version on the App Store, the one after it and what's new in it.
    var history = PurchaseVersionHistory([])
    /// "$59.99 a year"; nil when it wasn't read.
    var price: String?
    var group: Group?
    /// The paywall's picture for App Review; nil when it wasn't read.
    var hasReviewScreenshot: Bool?
    /// Every version's ID, the ones with Apple too.
    var versionIDs: [String] = []
    /// "a year", after its price.
    var period: String?

    /// Approved once, removed from sale too: its type isn't new to Apple.
    static let approvedStates: Set<String> = ["APPROVED", "DEVELOPER_REMOVED_FROM_SALE", "REMOVED_FROM_SALE"]

    var wasApproved: Bool {
        history.live != nil || state.map(Self.approvedStates.contains) == true
    }

    /// As Pricing → Promoted names it; nil for a group, which has no
    /// picture.
    var owner: PromotedPurchaseOwner? {
        switch kind {
        case .subscription: PromotedPurchaseOwner(kind: .subscription, id: id)
        case .inAppPurchase: PromotedPurchaseOwner(kind: .inAppPurchase, id: id)
        default: nil
        }
    }

    /// Apple doesn't have its next version: it wasn't sent, or came back.
    var isOutOfReview: Bool { history.next.map { $0.stage != .inReview } == true }
}
