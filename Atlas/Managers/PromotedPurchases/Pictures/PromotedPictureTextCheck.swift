//
//  PromotedPictureTextCheck.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// The words in a promoted purchase's picture, read with Vision. A price,
/// an offer or the word free refuses a picture an assistant sends and warns
/// about one the person chose: App Review rejects prices in what the App
/// Store shows (Guideline 2.3.7), and the App Store writes the price under
/// the picture itself.
enum PromotedPictureTextCheck {
    /// Reads the lines in an image; nil when Vision can't.
    typealias Reader = @Sendable (CGImage) async -> [String]?

    static let visionReader: Reader = { image in
        await ArtworkTextReader.read(image, language: "en")?.map(\.text)
    }

    /// Prices, offers, “free” and other rules' words in `lines`.
    static func findings(in lines: [String], appName: String) -> [ScreenshotTextFinding] {
        ScreenshotTextRules.findings(in: lines, appName: appName)
    }

    /// Why an assistant's picture is refused; nil when no words refuse it.
    static func refusal(for findings: [ScreenshotTextFinding]) -> String? {
        guard !findings.isEmpty else { return nil }
        let shown = findings.map(\.quotedPhrases).joined(separator: ", ")
        return "The picture shows \(shown). App Review rejects prices, offers and the word free in a purchase’s picture "
            + "(Guideline 2.3.7), and the App Store writes the name and price itself. Send one without words."
    }

    /// The same for a picture the person chose: they decide.
    static func warning(for findings: [ScreenshotTextFinding]) -> String? {
        guard let first = findings.first else { return nil }
        return String(localized: "It shows \(first.quotedPhrases). App Review may reject it for that.", comment: "kind:inline-warning · a promoted purchase's picture")
    }
}
