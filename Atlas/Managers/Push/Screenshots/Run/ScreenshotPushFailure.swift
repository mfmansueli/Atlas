//
//  ScreenshotPushFailure.swift
//  Atlas
//

import Foundation

/// Why one image didn't go, worded for the progress row: what failed and
/// what that means for the live screenshot.
enum ScreenshotPushFailure: Error, Hashable, Sendable {
    /// A part of the file didn't upload.
    case part(Int, count: Int, timedOut: Bool, detail: String)
    /// Apple accepted the file but couldn't process it.
    case processing(code: String)
    /// The live screenshot couldn't be downloaded to keep, so it wasn't
    /// replaced.
    case keepingCopy(detail: String)
    /// The live screenshot is still being processed in App Store Connect,
    /// so there's no image to keep yet and it wasn't replaced.
    case liveStillProcessing
    /// The PNG couldn't be made.
    case image
    /// The set already holds ten screenshots and none of them is this
    /// image's to replace.
    case setFull
    /// App Store Connect hasn't copied all the old version's screenshots
    /// into the version the push made.
    case stillCopying(versionString: String)
    /// The new language's page this push made isn't listed in the version
    /// yet.
    case stillAdding(language: String, versionString: String)
    /// The next version was already in App Store Connect, with other
    /// screenshots than the ones reviewed.
    case otherScreenshots(versionString: String)
    /// The App Asset Library has no place for a screenshot of this size.
    case librarySize(PixelSize, device: String)
    /// Uploaded to the App Asset Library, and not on the page yet: Apple is
    /// still processing it.
    case notPlacedYet
    /// The screenshots in the old set couldn't be moved to the App Asset
    /// Library, so the set stayed as it was.
    case oldSetNotMoved(detail: String)
    /// App Store Connect refused a request.
    case request(detail: String)

    /// The row's red line, with Apple's or the system's own words after
    /// "Details:". `replaces` says whether a live screenshot was there,
    /// which is what "stays" refers to.
    func text(replaces: Bool) -> String {
        let stays = replaces
            ? String(localized: "Nothing was replaced; the current screenshot stays.", comment: "kind:error · a screenshot push")
            : String(localized: "Nothing was added to the set.")
        switch self {
        case let .part(part, count, timedOut, detail):
            if timedOut { return String(localized: "Part \(part) of \(count) timed out. \(stays)") }
            return AppleErrorCopy(
                summary: String(localized: "Part \(part) of \(count) didn’t upload. \(stays) Try again.", comment: "kind:error · a screenshot push"),
                details: detail
            ).text
        case let .processing(code):
            let outcome = replaces ? String(
                localized: "The current screenshot stays.",
                comment: "kind:error · a screenshot push"
            ) : String(localized: "Nothing was added to the set.")
            return AppleErrorCopy(
                summary: String(localized: "Apple couldn’t process the image. \(outcome)", comment: "kind:error · a screenshot push"), details: code
            ).text
        case let .keepingCopy(detail):
            return AppleErrorCopy(
                summary: String(
                    localized: "Couldn’t keep a copy of the current screenshot, so it wasn’t replaced. Try again.",
                    comment: "kind:error · a screenshot push"
                ),
                details: detail
            ).text
        case .liveStillProcessing:
            return String(
                localized: "Not replaced: the current screenshot is still processing. Try again in a few minutes.",
                comment: "kind:error · a screenshot push"
            )
        case .image:
            return String(localized: "The image couldn’t be made. \(stays)")
        case .setFull:
            return String(localized: "The set already has 10 screenshots. \(stays)")
        case let .stillCopying(version):
            return String(
                localized: "App Store Connect is still copying the screenshots to \(version). Retry in a few minutes.",
                comment: "kind:error · Review & Push, an image for a version the push created"
            )
        case let .stillAdding(language, version):
            return String(
                localized: "App Store Connect is still adding \(language) to \(version). Retry in a few minutes.",
                comment: "kind:error · Review & Push, an image for a new language in a version the push created"
            )
        case let .otherScreenshots(version):
            return String(
                localized: "\(version) has other screenshots in App Store Connect now. Refresh, review and push again.",
                comment: "kind:error · Review & Push, an image for a version someone else started"
            )
        case let .librarySize(size, device):
            return String(localized: "Apple takes no \(device) screenshot of \(size.title). \(stays)", comment: "kind:error · a screenshot push")
        case .notPlacedYet:
            return String(localized: "Not on the page yet: Apple is still processing it. Retry in a few minutes.", comment: "kind:error · a screenshot push")
        case let .oldSetNotMoved(detail):
            return AppleErrorCopy(
                summary: String(
                    localized: "The current screenshots couldn’t move to the App Asset Library, so nothing changed. Try again.",
                    comment: "kind:error · a screenshot push"
                ),
                details: detail
            ).text
        case let .request(detail):
            return "\(detail) \(stays)"
        }
    }
}
