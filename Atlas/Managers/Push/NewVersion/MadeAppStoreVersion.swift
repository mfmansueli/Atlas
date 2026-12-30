//
//  MadeAppStoreVersion.swift
//  Atlas
//

import Foundation

/// The version a push writes a next version's changes into.
struct MadeAppStoreVersion: Hashable, Sendable {
    var id: String
    /// Its number in App Store Connect: another one than Atlas's when
    /// someone had already started the next version there.
    var versionString: String
    /// This push made it, so it holds only what App Store Connect copied
    /// from the version before. One that was there may have texts someone
    /// wrote since: those are checked before they're replaced.
    var isNew: Bool
}
