//
//  WaysToPayDebugState.swift
//  Atlas
//

#if DEBUG
import Foundation

/// What App Store Connect has for Lumen's subscriptions in a Ways to Pay
/// scene (board 112, `wp-*`).
enum WaysToPayDebugState: Hashable {
    /// Only all at once.
    case off
    /// Both ways on the App Store.
    case live
    /// Both, with new group prices for January 15, 2027.
    case scheduled
    /// Off, with Family Sharing on: Apple sells no extra seats.
    case familySharing
    /// The monthly plan and the group prices couldn't be read.
    case unread
    /// Nothing could be read.
    case failed
    /// Never arrives.
    case loading
}
#endif
