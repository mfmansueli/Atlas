//
//  PromotedPurchaseSheet.swift
//  Atlas
//

import Foundation

/// The sheet open over Pricing → Promoted.
enum PromotedPurchaseSheet: Identifiable, Hashable {
    /// Promote a Purchase…, with this one chosen when it's given (pictures
    /// were made for it before it was added).
    case promote(PromotedPurchaseOwner?)
    /// Edit… or Replace Picture… on a promoted one.
    case edit(PromotedPurchaseOwner)
    /// Stop Promoting…: what happens, before it's added.
    case stop(PromotedPurchaseOwner)

    var id: String {
        switch self {
        case .promote: "promote"
        case let .edit(owner): "edit.\(owner.key)"
        case let .stop(owner): "stop.\(owner.key)"
        }
    }
}
