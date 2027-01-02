//
//  AppleAdsScore+Ideas.swift
//  Atlas
//

import Foundation

extension AppleAdsScore {
    /// For putting words in order: no score goes after every score.
    var points: Int {
        if case let .value(score) = self { score } else { 0 }
    }

    /// "popularity 62", after a word; nil until it's known.
    var ideaSpeech: String? {
        switch self {
        case let .value(score): String(localized: "popularity \(score)", comment: "kind:accessibility-label · Check Words, after a word from Apple")
        case .none: String(localized: "no popularity score", comment: "kind:accessibility-label · Check Words, after a word from Apple")
        case .reading, .unread: nil
        }
    }
}
