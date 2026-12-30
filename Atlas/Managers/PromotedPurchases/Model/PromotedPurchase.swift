//
//  PromotedPurchase.swift
//  Atlas
//

import Foundation

/// One promotion App Store Connect has (`promotedPurchases`): the purchase
/// it shows and what Apple says about it. Its picture belongs to a version
/// of the purchase (`PurchaseVersion`), so where it stands is decided with
/// both (`PromotedPurchaseStatus`).
struct PromotedPurchase: Identifiable, Hashable, Sendable {
    /// What Apple says about the promotion itself.
    enum Review: String, Codable, Hashable, Sendable {
        case prepareForSubmission = "PREPARE_FOR_SUBMISSION"
        case inReview = "IN_REVIEW"
        case approved = "APPROVED"
        case rejected = "REJECTED"
    }

    /// The most promotions Apple takes for one app.
    static let limit = 20

    var id: String
    var owner: PromotedPurchaseOwner
    /// The purchase's own name, for one Pricing doesn't list.
    var name: String?
    var review: Review?
    /// Off: it's kept in App Store Connect but nobody sees it.
    var isEnabled = true
    /// Off: only the people the app itself shows it to see it.
    var isVisibleForAllUsers = true
}
