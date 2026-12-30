//
//  ChangeLiveDatesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Board 98: a version's texts and screenshots are read from the day the
/// version went live, not the push; what goes live when pushed keeps the
/// push's day; a version still on its way holds its changes as waiting.
@Suite("Analytics · the day a change went live")
struct ChangeLiveDatesTests {
    private let pushed = Date(timeIntervalSince1970: 1_794_000_000)
    private var live: Date { pushed.addingTimeInterval(5 * 86400) }

    private func change(_ id: String, section: AppWorkspaceSection = .storePage, title: String = "English (U.S.) · Subtitle") -> PendingChange {
        PendingChange(id: id, appID: "app", section: section, group: "", title: title, oldValue: "a", newValue: "b", requests: [])
    }

    private func record(_ changes: [PendingChange]) -> PushRecord {
        PushRecord(date: pushed, appID: "app", appName: "Alba", title: "", pushed: changes)
    }

    @Test func aVersionsTextIsReadFromTheDayTheVersionWentLive() throws {
        var dates = ChangeLiveDates()
        dates.versionLive["v1"] = live
        let measured = try #require(ChangeLog.changes(in: record([change("storePage.app.version.v1.en-US.subtitle")]), liveDates: dates).first)
        #expect(measured.date == live)
        #expect(measured.pushedAt == pushed)
        #expect(measured.versionID == "v1")
        #expect(measured.isLive)
    }

    @Test func aVersionStillOnItsWayHoldsItsChanges() throws {
        var dates = ChangeLiveDates()
        dates.current["app"] = ChangeLiveDates.Current(versionID: "v2", versionString: "1.2.2", isLive: false)
        let measured = try #require(ChangeLog.changes(in: record([change("storePage.app.version.v2.en-US.subtitle")]), liveDates: dates).first)
        #expect(measured.waitingVersion == "1.2.2")
        #expect(!measured.isLive)
        #expect(measured.pushDate == pushed)
    }

    /// The App Store version's: it was out before the push.
    @Test func promotionalTextGoesLiveWhenPushed() throws {
        var dates = ChangeLiveDates()
        dates.versionLive["v1"] = pushed.addingTimeInterval(-86400)
        let promo = change("storePage.app.version.v1.en-US.promotionalText", title: "English (U.S.) · Promotional Text")
        let measured = try #require(ChangeLog.changes(in: record([promo]), liveDates: dates).first)
        #expect(measured.date == pushed)
        #expect(measured.pushedAt == nil)
    }

    /// One push with the App Store's Promotional Text and the next version's
    /// texts: only those wait.
    @Test func theNextVersionsTextsWaitApartFromTheLiveOnes() {
        var dates = ChangeLiveDates()
        dates.current["app"] = ChangeLiveDates.Current(versionID: "v2", versionString: "1.2.2", isLive: false)
        let measured = ChangeLog.changes(in: record([
            change("storePage.app.version.v1.en-US.promotionalText"), change("storePage.app.version.v2.en-US.promotionalText"),
            change("storePage.app.version.v2.en-US.description"),
        ]), liveDates: dates)
        #expect(measured.map(\.waitingVersion) == [nil, "1.2.2"])
        #expect(measured.map(\.changeCount) == [1, 2])
        #expect(Set(measured.map(\.id)).count == 2)
    }

    @Test func aVersionAlreadyLiveBeforeThePushUsesThePush() {
        var dates = ChangeLiveDates()
        dates.versionLive["v1"] = pushed.addingTimeInterval(-86400)
        #expect(dates.live(versionID: "v1", appID: "app", pushedAt: pushed) == .since(pushed))
    }

    @Test func unknownVersionsKeepThePushDay() {
        #expect(ChangeLiveDates().live(versionID: "v9", appID: "app", pushedAt: pushed) == .since(pushed))
        #expect(ChangeLiveDates().live(versionID: nil, appID: "app", pushedAt: pushed) == .since(pushed))
    }

    @Test func aWaitingChangeHasNoResultYet() {
        var dates = ChangeLiveDates()
        dates.current["app"] = ChangeLiveDates.Current(versionID: "v2", versionString: "1.2.2", isLive: false)
        let measured = ChangeLog.changes(in: record([change("storePage.app.version.v2.en-US.subtitle")]), liveDates: dates)
        let dataset = AnalyticsDataset(appID: "app", appName: "Alba")
        #expect(measured.compactMap { ChangeResult.make($0, dataset: dataset, context: .empty) }.isEmpty)
    }
}
