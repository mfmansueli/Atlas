//
//  IdeasPause.swift
//  Atlas
//

import Foundation

/// The note over the ideas while Apple Ads asks Atlas to wait.
struct IdeasPause: Hashable, Sendable {
    /// How many of Apple's words are here already.
    let words: Int
    let wait: TimeInterval

    var title: String {
        String(localized: "Apple Ads asked for a pause", comment: "kind:title · Check Words, Ideas from Apple")
    }

    var text: String {
        let minutes = Int((wait / 60).rounded(.up))
        return switch (words, minutes) {
        case (0, ...1): String(localized: "The ideas come in about a minute, on their own.", comment: "kind:description · Ideas from Apple, a pause")
        case (0, _): String(localized: "The ideas come in about \(minutes) minutes, on their own.", comment: "kind:description · Ideas from Apple, a pause")
        case (1, ...1):
            String(localized: "1 word is here. The rest come in about a minute, on their own.", comment: "kind:description · Ideas from Apple, a pause")
        case (1, _):
            String(localized: "1 word is here. The rest come in about \(minutes) minutes, on their own.", comment: "kind:description · Ideas from Apple, a pause")
        case (_, ...1):
            String(localized: "\(words) words are here. The rest come in about a minute, on their own.", comment: "kind:description · Ideas from Apple, a pause")
        case (_, _):
            String(
                localized: "\(words) words are here. The rest come in about \(minutes) minutes, on their own.",
                comment: "kind:description · Ideas from Apple, a pause"
            )
        }
    }
}
