//
//  AppTagProblem.swift
//  Atlas
//

import Foundation

/// Why a tag can't be hidden or shown: in Review & Push while it waits, and
/// on its row when the push stops it.
enum AppTagProblem: LocalizedError, Hashable, Sendable {
    /// Nothing else would be shown.
    case last(String)
    /// Apple doesn't have the tag on the app any more.
    case gone(String)

    var text: String {
        switch self {
        case let .last(name):
            String(localized: "\(name) is the last tag shown, so it stays. Show another one first.", comment: "kind:error · App Tags in Review & Push")
        case let .gone(name):
            String(localized: "Apple doesn’t have \(name) on this app any more. Discard this change.", comment: "kind:error · App Tags in Review & Push")
        }
    }

    var errorDescription: String? { text }
}
