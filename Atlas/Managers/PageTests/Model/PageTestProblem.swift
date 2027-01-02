//
//  PageTestProblem.swift
//  Atlas
//

import Foundation

/// Why a test being prepared can't be submitted.
enum PageTestProblem: Hashable, Sendable {
    /// The app isn't on the App Store: there's no page to test against.
    case noLivePage
    case noVersions
    /// A version is the same as the page now.
    case nothingNew(version: UUID, title: String)
    /// The version's icon isn't in the build on the App Store.
    case iconMissing(version: UUID, title: String, buildNumber: String?)

    var versionID: UUID? {
        switch self {
        case .noLivePage, .noVersions: nil
        case let .nothingNew(version, _), let .iconMissing(version, _, _): version
        }
    }

    /// On the version's card: "This icon isn’t in build 204, the one on the
    /// App Store."
    var cardText: String? {
        switch self {
        case .noLivePage, .noVersions: nil
        case .nothingNew:
            String(localized: "Nothing is new in this version yet. Click Edit…", comment: "kind:error · page test, on a version’s card")
        case let .iconMissing(_, _, build?):
            String(localized: "This icon isn’t in build \(build), the one on the App Store.", comment: "kind:error · page test, on a version’s card")
        case .iconMissing(_, _, nil):
            String(localized: "This icon isn’t in the app on the App Store.", comment: "kind:error · page test, on a version’s card")
        }
    }

    /// Beside Submit the Test…, which waits for it.
    var footer: String {
        switch self {
        case .noLivePage:
            String(localized: "A test needs the app on the App Store.", comment: "kind:description · page test, why Submit is off")
        case .noVersions:
            String(localized: "Add a version first.", comment: "kind:description · page test, why Submit is off")
        case let .nothingNew(_, title):
            String(localized: "\(title) needs something new.", comment: "kind:description · page test, why Submit is off; the variable is “Version B”")
        case let .iconMissing(_, title, _):
            String(
                localized: "\(title) can’t start with an icon that isn’t in the app.",
                comment: "kind:description · page test, why Submit is off; the variable is “Version B”"
            )
        }
    }
}
