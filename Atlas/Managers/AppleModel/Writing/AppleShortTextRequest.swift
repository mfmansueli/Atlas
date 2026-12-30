//
//  AppleShortTextRequest.swift
//  Atlas
//

import Foundation

/// One language's promotional text to write: from what the store page
/// already says in it.
struct AppleShortTextRequest: Hashable, Identifiable, Sendable {
    /// "de-DE".
    var localeCode: String
    /// "German".
    var languageName: String
    var appName: String
    var subtitle: String
    var description: String
    /// The promotional text there now; "" when there's none.
    var current: String
    /// Apple's limit, in characters.
    var limit: Int

    var id: String { localeCode }
}
