//
//  PageTestFailure.swift
//  Atlas
//

import Foundation

/// A page test's failures in Atlas's words.
enum PageTestFailure {
    /// "Version B wasn’t sent in German."
    static func summary(of error: any Error, version: String, language: String?) -> String {
        if case let .fileMissing(fileName)? = error as? ProductPageScreenshotsPushError {
            return String(
                localized: "“\(fileName)” isn’t on this Mac anymore. Choose it again in \(version).",
                comment: "kind:error · page test; the second variable is “Version B”"
            )
        }
        if case let .refused(fileName, _)? = error as? ProductPageScreenshotsPushError {
            return String(
                localized: "Apple couldn’t process “\(fileName)” of \(version).", comment: "kind:error · page test; the second variable is “Version B”"
            )
        }
        guard let language else {
            return String(localized: "\(version) wasn’t made.", comment: "kind:error · page test; the variable is “Version B”")
        }
        return String(localized: "\(version) wasn’t sent in \(language).", comment: "kind:error · page test; “Version B wasn’t sent in German.”")
    }

    /// `summary`, then what to do about the error. Atlas's own errors
    /// already say it.
    static func copy(_ summary: String, error: any Error) -> AppleErrorCopy {
        switch error as? ProductPageScreenshotsPushError {
        case .fileMissing: AppleErrorCopy(summary: summary, details: nil)
        case let .refused(_, details): AppleErrorCopy(summary: summary, details: details)
        default: AppleErrorCopy(summary, error: error)
        }
    }
}
