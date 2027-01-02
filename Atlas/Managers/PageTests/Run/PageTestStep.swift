//
//  PageTestStep.swift
//  Atlas
//

import Foundation

/// What making a page test is doing now.
enum PageTestStep: Hashable, Sendable {
    case checking
    case creating
    /// "Version A", in a language ("German"), and how many screenshots or
    /// App Previews went of how many, as the upload says it.
    case sending(version: String, language: String, detail: String?)
    case starting
    case removingDraft

    var title: String {
        switch self {
        case .checking: String(localized: "Checking for another test", comment: "kind:progress-step · page test")
        case .creating: String(localized: "Making the test", comment: "kind:progress-step · page test")
        case let .sending(version, language, _):
            String(localized: "\(version) in \(language)", comment: "kind:progress-step · page test; “Version A in German”")
        case .starting: String(localized: "Starting the test", comment: "kind:progress-step · page test")
        case .removingDraft: String(localized: "Deleting the unfinished draft", comment: "kind:progress-step · page test")
        }
    }

    var detail: String? {
        if case let .sending(_, _, detail) = self { detail } else { nil }
    }
}
