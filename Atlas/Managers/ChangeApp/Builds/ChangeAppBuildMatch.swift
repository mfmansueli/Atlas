//
//  ChangeAppBuildMatch.swift
//  Atlas
//

import Foundation

/// Which uploaded build carries a change (board 100): the newest build of
/// the version being prepared that was uploaded after the change was done
/// and that Apple didn't refuse. Atlas can't see a build's commit, so the
/// builds uploaded after the commit are the ones taken to include it.
enum ChangeAppBuildMatch {
    /// The build that includes the change, or nil while none came.
    static func build(in builds: [ReleaseBuild], after finished: Date) -> ReleaseBuild? {
        builds
            .filter { build in
                guard let uploaded = build.uploaded, uploaded > finished, !build.isExpired else { return false }
                return build.processing != .failed && build.processing != .invalid
            }
            .max { ($0.uploaded ?? .distantPast) < ($1.uploaded ?? .distantPast) }
    }

    /// How often Atlas looks while a change waits for its build.
    static let interval: Duration = .seconds(5 * 60)
}
