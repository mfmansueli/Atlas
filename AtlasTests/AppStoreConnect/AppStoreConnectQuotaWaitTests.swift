//
//  AppStoreConnectQuotaWaitTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Until when a key whose hour is used up waits: what Apple says, else what
/// its counts say, else an hour.
@Suite("AppStoreConnectQuota · the wait")
struct AppStoreConnectQuotaWaitTests {
    private let start = Date(timeIntervalSince1970: 1_798_000_000)

    @Test func withoutACountItsAnHour() {
        let wait = AppStoreConnectQuota().wait(keyID: "A", now: start)
        #expect(wait.until == start + 3600)
        #expect(wait.isEstimate)
    }

    @Test func applesCountsSayWhenThereIsRoom() {
        let quota = AppStoreConnectQuota()
        quota.record(header: "user-hour-lim:3600;user-hour-rem:3300;", keyID: "A", at: start)
        quota.record(header: "user-hour-lim:3600;user-hour-rem:0;", keyID: "A", at: start + 3120)
        let wait = quota.wait(keyID: "A", now: start + 3120)
        #expect(wait.until == start + 3600)
        #expect(wait.isEstimate)
        #expect(quota.wait(keyID: "B", now: start + 3120).until == start + 6720, "another key's own")
    }

    @Test func whatAppleSaidComesFirst() {
        let quota = AppStoreConnectQuota()
        quota.noteRetry(after: 480, keyID: "A", at: start)
        let wait = quota.wait(keyID: "A", now: start)
        #expect(wait.until == start + 480)
        #expect(!wait.isEstimate)
        #expect(quota.wait(keyID: "A", now: start + 500).isEstimate, "that time is over")
        quota.noteRetry(after: nil, keyID: "A", at: start + 1)
        #expect(quota.wait(keyID: "A", now: start + 1).isEstimate, "the last refusal said nothing")
    }

    @Test func neverUnderAMinute() {
        let quota = AppStoreConnectQuota()
        quota.noteRetry(after: 2, keyID: "A", at: start)
        #expect(quota.wait(keyID: "A", now: start).until == start + 60)
    }
}
