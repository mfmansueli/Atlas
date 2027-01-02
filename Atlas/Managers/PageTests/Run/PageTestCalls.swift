//
//  PageTestCalls.swift
//  Atlas
//

import Foundation
import Observation

/// Makes a page test's calls one at a time within Apple's hourly budget: a
/// used up hour is waited out first, and a 429 pauses and tries again a few
/// times, like the other runs in Review & Push.
@MainActor
@Observable
final class PageTestCalls {
    /// While the hourly budget is used up: when the calls go on.
    private(set) var pausedUntil: Date?
    /// While Apple asks for fewer requests a minute: when they go on.
    private(set) var shortPauseUntil: Date?

    @ObservationIgnored let rate: RequestRateTracker
    @ObservationIgnored let now: () -> Date
    @ObservationIgnored let sleep: @Sendable (Duration) async throws -> Void
    @ObservationIgnored private let retries: Int

    init(
        rate: RequestRateTracker = RequestRateTracker(), retries: Int = 3, now: @escaping () -> Date = { .now },
        sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    ) {
        self.rate = rate
        self.retries = retries
        self.now = now
        self.sleep = sleep
    }

    /// What the page says while it waits for Apple; nil while it doesn't.
    var pauseText: String? {
        (shortPauseUntil ?? pausedUntil).map(RateLimitRefusals.shortPauseText(until:))
    }

    @discardableResult
    func callAsFunction<Result>(_ operation: () async throws -> Result) async throws -> Result {
        var refusals = 0
        var short = RateLimitRefusals()
        while true {
            try await waitForBudget()
            do {
                let result = try await operation()
                rate.note(nil)
                return result
            } catch AppStoreConnectError.rateLimited {
                if short.isShort(reported: rate.reportedRemaining) {
                    rate.note(nil)
                    shortPauseUntil = now().addingTimeInterval(RateLimitRefusals.shortWait)
                    continue
                }
                rate.note(AppStoreConnectRateLimit(limit: rate.rateLimit.limit, remaining: 0))
                refusals += 1
                if refusals > retries { throw AppStoreConnectError.rateLimited }
            } catch {
                rate.note(nil)
                throw error
            }
        }
    }

    private func waitForBudget() async throws {
        defer {
            shortPauseUntil = nil
            pausedUntil = nil
        }
        if let resume = shortPauseUntil { try await wait(until: resume) }
        while rate.rateLimit.remaining <= 0 {
            let resume = rate.nextHour()
            pausedUntil = resume
            try await wait(until: resume)
            if rate.rateLimit.remaining <= 0 { rate.startNewHour() }
        }
    }

    private func wait(until date: Date) async throws {
        while now() < date {
            try await sleep(.seconds(1))
        }
    }
}
