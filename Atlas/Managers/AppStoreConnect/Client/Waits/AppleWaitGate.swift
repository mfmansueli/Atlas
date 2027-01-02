//
//  AppleWaitGate.swift
//  Atlas
//

import Foundation

/// A key Apple asked for fewer requests: its sections' reads wait behind
/// this until one of them goes through (`AppleWaitCenter`).
struct AppleWaitGate {
    /// How often one read is tried before an end that's only worked out:
    /// the hour is a rolling one, and other tools may have stopped.
    static let tryEvery: TimeInterval = 10 * 60

    var wait: AppleWait
    /// When one read goes alone, to find out.
    var nextTry: Date
    /// The read that's finding out.
    var trying: Int?
    /// Which refusals pass in a minute, as a push takes them.
    var refusals: RateLimitRefusals
    /// The sections that said they wait: one that asks again says so at
    /// once.
    var toldBy: Set<AppWorkspaceSection> = []

    /// The gate after `refusal` at `date`; `before` is the one whose wait
    /// was over.
    init(_ refusal: AppleRefusal, at date: Date, after before: AppleWaitGate? = nil) {
        var refusals = before?.refusals ?? RateLimitRefusals()
        let wait = refusals.isShort(reported: refusal.reported)
            ? AppleWait(from: date, until: date.addingTimeInterval(RateLimitRefusals.shortWait))
            : refusal.hour
        self.refusals = refusals
        self.wait = before.map { wait.going(since: $0.wait.startedAt) } ?? wait
        toldBy = before?.toldBy ?? []
        nextTry = Self.nextTry(after: date, wait: self.wait)
    }

    /// A read tried before the end was refused too.
    mutating func refusedEarly(at date: Date) {
        trying = nil
        nextTry = Self.nextTry(after: date, wait: wait)
    }

    private static func nextTry(after date: Date, wait: AppleWait) -> Date {
        wait.isEstimate ? min(wait.until, date.addingTimeInterval(tryEvery)) : wait.until
    }
}
