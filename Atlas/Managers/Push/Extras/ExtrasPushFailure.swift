//
//  ExtrasPushFailure.swift
//  Atlas
//

import Foundation

/// Why one extra didn't go, worded for its progress row: what failed and
/// what that means for the App Store page.
enum ExtrasPushFailure: Error, Hashable, Sendable {
    /// The made file couldn't be read from this Mac.
    case file(detail: String)
    /// App Store Connect has no asset library for the app.
    case noLibrary(detail: String)
    /// No placement group of this type takes a file of this size.
    case noMatchingGroup(placementType: String, pixelSize: PixelSize, isVideo: Bool, accepted: [PixelSize])
    /// A part of the file didn't upload.
    case part(Int, count: Int, timedOut: Bool, detail: String)
    /// Apple couldn't process the file, with its reasons if it gave any.
    case processing(state: String, details: String?)
    /// Apple was still processing the file when the push stopped waiting.
    case processingTimedOut
    /// The device's App Preview group is full and this one replaces none
    /// of them.
    case previewsFull(group: String, limit: Int)
    /// The placement was refused after what was in its slot was taken off:
    /// `restored` says whether that came back.
    case placing(detail: String, restored: Bool)

    /// The row's red line, with Apple's or the system's own words after
    /// "Details:".
    var text: String {
        switch self {
        case let .file(detail):
            return Self.text(String(localized: "Couldn’t read the file. Nothing was sent.", comment: "kind:error"), details: detail)
        case let .noLibrary(detail):
            return Self.text(
                String(localized: "App Store Connect has no asset library for this app. Nothing was sent.", comment: "kind:error"), details: detail
            )
        case let .noMatchingGroup(placementType, pixelSize, isVideo, accepted):
            let place = ExtrasPushKind.name(ofPlacementType: placementType)
            let file = isVideo ? String(localized: "a \(pixelSize.title) video") : String(localized: "a \(pixelSize.title) image")
            guard !accepted.isEmpty else { return String(localized: "App Store Connect doesn’t take \(file) for \(place). Nothing was sent.") }
            let sizes = accepted.map(\.title).formatted(.list(type: .or))
            // "the product page header" starts this sentence.
            let opening = place.prefix(1).uppercased() + place.dropFirst()
            return String(localized: "\(opening) takes \(sizes), not \(file). Nothing was sent.")
        case let .part(part, count, timedOut, detail):
            if timedOut { return String(localized: "Part \(part) of \(count) timed out. Nothing was placed. Try again.") }
            return Self.text(
                String(localized: "Part \(part) of \(count) didn’t upload. Nothing was placed. Try again.", comment: "kind:error"), details: detail
            )
        case let .processing(state, details):
            return Self.text(
                String(localized: "Apple couldn’t process the file. Nothing was placed.", comment: "kind:error"), details: details ?? state
            )
        case .processingTimedOut:
            return String(localized: "The file is with Apple but still processing. Retry Failed places it once ready.")
        case let .previewsFull(group, limit):
            return String(
                localized: "\(group) is full at \(limit) App Previews. Nothing was sent."
            )
        case let .placing(detail, restored):
            let summary = restored
                ? String(localized: "Apple refused it. The old one was restored.", comment: "kind:error · an App Store header, search image or preview")
                : String(
                    localized: "Apple refused it. The old one was removed and couldn’t be restored.",
                    comment: "kind:error · an App Store header, search image or preview"
                )
            return Self.text(summary, details: detail)
        }
    }

    /// Apple's or the system's own words only ever go in Details.
    private static func text(_ summary: String, details: String) -> String {
        AppleErrorCopy(summary: summary, details: details).text
    }
}
