//
//  ScreenshotsBannerContent.swift
//  Atlas
//

import Foundation

/// The banner over the Sets matrix: no version to push to (a warning, with
/// the next version's number to create), a new version that waits in
/// Review & Push, one that's locked with App Review, or renders failing their checks (an error naming the
/// first one).
enum ScreenshotsBannerContent: Hashable, Sendable {
    case noVersion(title: String, message: String, next: String)
    /// The live version can't change, and the next one waits in Review &
    /// Push: pushing it makes the version screenshots go to. Text only: the
    /// toolbar's "N not pushed" opens Review & Push.
    case versionQueued(title: String, message: String)
    /// The next version is with App Review, or approved and not out yet: its
    /// card on the Overview can take it back.
    case versionLocked(title: String, message: String)
    case failedChecks(title: String, message: String, first: ScreenshotCellKey)
}
