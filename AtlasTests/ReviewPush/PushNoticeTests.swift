//
//  PushNoticeTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The banner's words are true: a push stopped by Apple's hourly limit
/// doesn't go on by itself, and Apple's hour is rolling.
@Suite("Push notice")
struct PushNoticeTests {
    @Test func theHourlyLimitPromisesNothing() {
        let push = PushNotice.rateLimited
        #expect(push.kind == .rateLimited)
        #expect(push.message == "What wasn’t sent stays in Review & Push. Push again in a few minutes.")
        #expect(!push.message.contains("resume"))
    }

    @Test func aReadAtTheLimitHasNothingToPush() {
        let read = PushNotice.readsRateLimited
        #expect(read.kind == .rateLimited)
        #expect(read.title == PushNotice.rateLimited.title)
        #expect(read.message == "Try again in a few minutes.")
    }
}
