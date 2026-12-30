//
//  AppPreviewSetPushError.swift
//  Atlas
//

import Foundation

/// Why App Previews changed by hand didn't reach App Store Connect, beyond
/// what a product page's own App Previews share
/// (`ProductPageScreenshotsPushError`: no file uploads, Apple refused or
/// was still processing a video).
enum AppPreviewSetPushError: LocalizedError, Equatable {
    /// The video left this Mac's Atlas folder.
    case fileMissing(fileName: String)
    /// More than a set takes.
    case tooMany(count: Int)
    /// App Store Connect hasn't copied the version before's App Previews
    /// into the version the push made.
    case stillCopying
    /// The version was in App Store Connect already, with other App Previews
    /// than the ones the change was made for.
    case otherAppPreviews

    var errorDescription: String? {
        switch self {
        case let .fileMissing(fileName):
            String(localized: "“\(fileName)” isn’t on this Mac anymore. Choose the App Preview again.", comment: "kind:error")
        case let .tooMany(count):
            String(localized: "\(count) App Previews in one set. A set takes up to 3.", comment: "kind:error")
        case .stillCopying:
            String(
                localized: "App Store Connect is still copying the App Previews to the new version. Retry in a few minutes.",
                comment: "kind:error · Review & Push, App Previews for a version the push created"
            )
        case .otherAppPreviews:
            String(
                localized: "The next version has other App Previews in App Store Connect now. Change them again in Screenshots.",
                comment: "kind:error · Review & Push, App Previews for a version someone else started"
            )
        }
    }
}
