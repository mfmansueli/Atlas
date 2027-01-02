//
//  AppleRefusal.swift
//  Atlas
//

import Foundation

/// What's known of a 429 that reached whoever asked.
struct AppleRefusal: Hashable, Sendable {
    /// What Apple last said is left this hour; nil when it said nothing.
    var reported: Int?
    /// The wait when the hour is used up.
    var hour: AppleWait
}
