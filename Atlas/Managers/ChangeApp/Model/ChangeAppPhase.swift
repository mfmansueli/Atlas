//
//  ChangeAppPhase.swift
//  Atlas
//

import Foundation

/// Where a change to the app's code stands (board 100): Claude Code works
/// on the branch, the change is there (diff), it failed (amber, Try
/// Again), the person closed the diff and Atlas waits for a build with the
/// fix, or that build arrived (“Build 45 includes the fix”).
enum ChangeAppPhase: String, Codable, Hashable, Sendable {
    case running
    case changed
    case failed
    /// The person stopped the run: the sheet offers to start again.
    case stopped
    case waitingForBuild
    case buildReady

    /// The run is done with the code: Atlas only follows the build now.
    var isFollowingBuild: Bool {
        self == .waitingForBuild || self == .buildReady
    }
}
