//
//  PromotedAppSupportState.swift
//  Atlas
//

import Foundation

/// Whether the app can finish a purchase somebody makes on the App Store.
/// Apple doesn't say: Atlas looks in the project, or asks.
enum PromotedAppSupportState: Hashable, Sendable {
    /// No project to look in, and nobody was asked.
    case unknown
    case supported
    /// The code isn't there: promoted purchases show once it is.
    case missing
    /// The code is in the project, and the version on the App Store is
    /// still the one without it.
    case waitingForBuild

    /// People who buy on the App Store wouldn't get what they paid for yet.
    var isMissing: Bool { self == .missing || self == .waitingForBuild }
}
