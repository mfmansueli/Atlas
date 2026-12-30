//
//  AppTagFacts.swift
//  Atlas
//

import Foundation

/// What a queued App Tags change knows besides its request: enough to tell,
/// before a push, that it would leave the app without tags.
struct AppTagFacts: Hashable, Codable, Sendable {
    var name: String
    /// The tags App Store Connect showed when it was last read, by ID.
    var shownAtApple: [String]
    /// Apple took the tag off the app since; nil until that's seen.
    var isGone: Bool?
}
