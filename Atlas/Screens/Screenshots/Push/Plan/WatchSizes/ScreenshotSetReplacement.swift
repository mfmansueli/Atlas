//
//  ScreenshotSetReplacement.swift
//  Atlas
//

import Foundation

/// The Apple Watch set that takes another one's place when a language's
/// screenshots change size: App Store Connect has a set per size, so the new
/// ones don't go where the old ones are.
struct ScreenshotSetReplacement: Hashable, Sendable {
    /// The plan group with what goes in it, when something does.
    var groupID: ScreenshotPlanGroup.ID
    /// What it shows before the push.
    var liveSet: LiveScreenshotSet?
}
