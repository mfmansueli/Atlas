//
//  AppStoreConnectReadRetry.swift
//  Atlas
//

import Foundation

/// How a read (`GET`) is asked again after Apple's server failed on it
/// (a 5xx, `AppStoreConnectError.isServerFailure`, the same test the
/// product page push recovery uses). A read changes nothing, so asking
/// again is safe, and Apple's 500s on reads usually pass: on Atlas's own
/// app (2026-11-22), Pricing's first read after a push that had just made
/// two subscriptions and their 175 prices waited 12 s for
/// `UNEXPECTED_ERROR`, while the same read a moment later answered in
/// 0.3 s. A limit per minute passes too, so it's waited for
/// (`AppStoreConnectMinuteLimit`). Refusals (4xx), the hourly limit and
/// being offline aren't asked again: they don't pass in a moment.
struct AppStoreConnectReadRetry: Sendable {
    /// The wait before each new try, in order: one try more per pause.
    var pauses: [Duration]
    /// The wait before each new try after a limit per minute, when Apple
    /// didn't say how long: more than a minute in all.
    var minutePauses: [Duration] = [.seconds(10), .seconds(20), .seconds(35)]
    var sleep: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }

    /// Two more tries, about 3 seconds in all.
    static let standard = AppStoreConnectReadRetry(pauses: [.seconds(1), .seconds(2)])
    /// Tests: the same tries, without waiting.
    static let immediate = AppStoreConnectReadRetry(pauses: [.zero, .zero], minutePauses: [.zero, .zero, .zero])
    /// One try only.
    static let never = AppStoreConnectReadRetry(pauses: [], minutePauses: [])

    /// `read`'s answer, asking again after each pause while Apple's server
    /// fails or the minute's limit is reached; the last failure is thrown.
    /// Cancelling stops the waiting. `onMinuteLimit` hears how long it
    /// waits for that limit, each time.
    func run<Value>(
        _ read: () async throws -> Value, onMinuteLimit: (Duration) async -> Void = { _ in }
    ) async throws -> Value {
        var pauses = pauses[...]
        var minutePauses = minutePauses[...]
        while true {
            do {
                return try await read()
            } catch let error as AppStoreConnectError where error.isServerFailure {
                guard let pause = pauses.popFirst() else { throw error }
                try await sleep(pause)
            } catch let limit as AppStoreConnectMinuteLimit {
                guard let pause = minutePauses.popFirst() else { throw AppStoreConnectError.rateLimited }
                let wait = limit.retryAfter ?? pause
                await onMinuteLimit(wait)
                try await sleep(wait)
            }
        }
    }
}
