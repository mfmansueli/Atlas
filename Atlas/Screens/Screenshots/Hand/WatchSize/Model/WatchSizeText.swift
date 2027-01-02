//
//  WatchSizeText.swift
//  Atlas
//

import Foundation

/// How the Apple Watch size is written and read out, wherever it changes:
/// the size sheet, the page, Review & Push and Restore (README-DS §33).
enum WatchSizeText {
    /// "422 by 514 pixels", for VoiceOver.
    static func spoken(_ size: PixelSize) -> String {
        String(localized: "\(size.width) by \(size.height) pixels", comment: "kind:accessibility-label · an Apple Watch screenshot size")
    }

    /// "5 in English (U.S.), 5 in German and 5 in Japanese"; past three
    /// languages "5 in each of 12 languages".
    static func shares(_ shares: [ScreenshotSizeSwap.Share]) -> String {
        guard shares.count > 3, let first = shares.first else {
            return joined(shares.map { String(localized: "\($0.count) in \($0.locale.name)", comment: "kind:description · screenshots in a language") })
        }
        return shares.allSatisfy { $0.count == first.count }
            ? String(localized: "\(first.count) in each of \(shares.count) languages", comment: "kind:description · screenshots in every language")
            : String(localized: "In \(shares.count) languages", comment: "kind:description · screenshots in languages with different counts")
    }

    /// "a, b and c", without a comma before "and".
    static func joined(_ parts: [String]) -> String {
        guard let last = parts.last, parts.count > 1 else { return parts.first ?? "" }
        return String(localized: "\(parts.dropLast().joined(separator: ", ")) and \(last)")
    }

    /// "December 28".
    static func day(_ date: Date) -> String { date.formatted(.dateTime.month(.wide).day()) }

    /// "December 28, 14:32".
    static func moment(_ date: Date) -> String {
        "\(day(date)), \(date.formatted(date: .omitted, time: .shortened))"
    }
}
