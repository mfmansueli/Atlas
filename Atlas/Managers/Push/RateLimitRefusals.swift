//
//  RateLimitRefusals.swift
//  Atlas
//

import Foundation

/// How a push takes Apple's 429s on one request. Apple documents the hour's
/// quota only, and some answers also count a minute
/// (`AppStoreConnectMinuteLimit`): while Apple's own count says requests are
/// left this hour, a refusal is waited out for a minute, a few times, before
/// the hour counts as used up.
struct RateLimitRefusals {
    static let shortWait: TimeInterval = 60
    static let shortWaits = 3

    private var waited = 0

    /// Whether the refusal that just came passes in a minute. `reported` is
    /// what Apple last said is left this hour; nil when it said nothing.
    mutating func isShort(reported: Int?) -> Bool {
        guard let reported, reported > 0, waited < Self.shortWaits else { return false }
        waited += 1
        return true
    }

    /// What the push's progress says meanwhile.
    static func shortPauseText(until date: Date) -> String {
        let time = date.formatted(date: .omitted, time: .shortened)
        return String(localized: "Paused: Apple asked for fewer requests. Resumes at \(time).", comment: "kind:description · a push in progress")
    }
}
