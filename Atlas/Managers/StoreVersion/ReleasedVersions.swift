//
//  ReleasedVersions.swift
//  Atlas
//

import Foundation

/// Which of an app's versions people have, for what compares versions:
/// Stability and Analytics put the version on the App Store against the
/// one before it, and say nothing about the next one until it's out.
/// Without anything read, every version counts as out.
struct ReleasedVersions: Hashable, Sendable {
    /// The version on the App Store, one per platform.
    var live: Set<String> = []
    /// App Store Connect's next version, one per platform.
    var next: Set<String> = []

    /// Whether people have `version` or had it: no newer than the version
    /// on the App Store. TestFlight's versions can show up in Apple's
    /// reports before that.
    func isOut(_ version: String) -> Bool {
        if live.contains(version) { return true }
        guard let newest = live.max(by: AppVersionOrder.isBefore) else { return !next.contains(version) }
        return !AppVersionOrder.isBefore(newest, version)
    }
}
