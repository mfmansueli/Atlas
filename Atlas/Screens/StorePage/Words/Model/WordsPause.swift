//
//  WordsPause.swift
//  Atlas
//

import Foundation

/// Some words wait for their turn: Apple's search asked for a pause, or
/// this minute's requests are used up. They come on their own.
struct WordsPause: Hashable, Sendable {
    /// Apple refused, instead of Atlas holding back.
    let isRefused: Bool
    let done: Int
    let total: Int

    var title: String {
        isRefused
            ? String(localized: "Apple’s search asked for a pause", comment: "kind:title · Check Words, some words wait")
            : String(localized: "The other words come in turns", comment: "kind:title · Check Words, more words than Apple answers in a minute")
    }

    var text: String {
        let left = total - done
        let progress = String(localized: "\(done) of \(total) words are done.", comment: "kind:description · Check Words, before how many are left")
        let rest = switch left {
        case ...1:
            String(localized: "The last one comes in about a minute, on its own.", comment: "kind:description · Check Words, one word waits")
        case ...StoreRatingPace.perMinute:
            String(localized: "The other \(left) come in about a minute, on their own.", comment: "kind:description · Check Words, words that wait")
        default:
            String(localized: "The other \(left) come in a few minutes, on their own.", comment: "kind:description · Check Words, words that wait")
        }
        return "\(progress) \(rest)"
    }
}
