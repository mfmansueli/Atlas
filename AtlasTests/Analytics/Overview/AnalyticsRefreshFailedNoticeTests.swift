//
//  AnalyticsRefreshFailedNoticeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Board 95's error: a check failed while earlier numbers show. Atlas's
/// words, the day the numbers are from, Try Again, and Apple's code only
/// under Show Details.
@MainActor
@Suite("Analytics · a failed check over earlier numbers")
struct AnalyticsRefreshFailedNoticeTests {
    private let newest = AnalyticsTestData.through.date

    private func choose(newest: Date?, details: String? = nil) -> AnalyticsPageNotice? {
        AnalyticsPageNotice.choose(AnalyticsPageNotice.Inputs(
            availability: .ready(since: nil, days: 90), activity: .failed("Analytics didn’t load."), appName: "Alba", newest: newest,
            failureDetails: details
        ))
    }

    @Test func earlierNumbersTurnTheFailureIntoTryAgain() throws {
        let notice = try #require(choose(newest: newest, details: "503"))
        #expect(notice == .refreshFailed(newest: newest, details: "503"))
        #expect(notice.title(appName: "Alba") == "Couldn’t read the new reports.")
        #expect(notice.message(now: newest)?.hasSuffix("Try again in a few minutes.") == true)
        #expect(notice.action == .tryAgain)
        #expect(notice.details == "503")
        #expect(notice.bannerKind == .warning)
        #expect(AnalyticsNoticeAction.tryAgain.title == "Try Again")
    }

    @Test func withoutNumbersTheFailureStaysAsItWas() {
        #expect(choose(newest: nil) == .failed("Analytics didn’t load."))
        #expect(AnalyticsPageNotice.failed("x").details == nil)
    }

    @Test func theStoreKeepsApplesWordsApart() {
        let store = AnalyticsStore()
        let copy = AppleErrorCopy(summary: "Analytics didn’t load.", details: "App Store Connect answered 503.")
        store.setFailure(copy, for: "1")
        #expect(store.activity(for: "1") == .failed(copy.text))
        #expect(store.refreshFailure(for: "1") == copy)
        store.setActivity(.idle, for: "1")
        #expect(store.refreshFailure(for: "1") == nil)
    }
}
