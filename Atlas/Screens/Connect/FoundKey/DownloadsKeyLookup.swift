//
//  DownloadsKeyLookup.swift
//  Atlas
//

import Foundation

/// What Atlas found when it looked in Downloads for an App Store Connect
/// key (board 102). A lookup that couldn't even read the folder is no
/// lookup at all (nil), and Connect shows its usual form.
enum DownloadsKeyLookup: Equatable, Sendable {
    /// The newest `AuthKey_*.p8` that reads as a key.
    case found(FoundKeyFile)
    /// No such file, or none that reads as a key.
    case missing

    var file: FoundKeyFile? {
        if case let .found(file) = self { return file }
        return nil
    }
}
