//
//  StoreNextVersion.swift
//  Atlas
//

import Foundation

/// The version after the one on the App Store, wherever it is by now.
enum StoreNextVersion: Hashable, Sendable {
    /// Nothing written yet: the version Atlas would start, with the number
    /// after the latest. Nothing is kept of it.
    case suggested(QueuedAppVersion)
    /// Started on this Mac; App Store Connect doesn't have it. It's created
    /// there by the first push.
    case draft(QueuedAppVersion)
    /// App Store Connect's own, with its number and state.
    case apple(StorePageVersion)

    var versionString: String {
        switch self {
        case let .suggested(version), let .draft(version): version.versionString
        case let .apple(version): version.versionString
        }
    }

    /// The version changes are tied to until App Store Connect has it; nil
    /// once it does.
    var local: QueuedAppVersion? {
        switch self {
        case let .suggested(version), let .draft(version): version
        case .apple: nil
        }
    }

    /// App Store Connect's version, once it has one.
    var apple: StorePageVersion? {
        guard case let .apple(version) = self else { return nil }
        return version
    }
}
