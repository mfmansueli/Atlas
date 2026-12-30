//
//  PriceChangePreviewType.swift
//  Atlas
//

import Foundation

/// What a proposed price does to the people subscribed now, as App Store
/// Connect names it in `subscriptionPriceChangePreviews`.
enum PriceChangePreviewType: String, CaseIterable, Hashable, Sendable {
    /// It goes up, and they can keep what they pay.
    case increase = "INCREASE_PRESERVABLE"
    /// It goes down for everyone.
    case decrease = "DECREASE_NOT_PRESERVABLE"
    /// It goes up for some and down for others, by seats.
    case mixed = "MIXED_NOT_PRESERVABLE"
    case noChange = "NO_CHANGE"
}
