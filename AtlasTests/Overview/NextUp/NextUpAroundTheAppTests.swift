//
//  NextUpAroundTheAppTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Board 97 outside the Overview: the menu bar's per-app lines and Free's
/// Pro line, the sidebar's amber blocker badge; and board 98's toast after
/// a push that waits for a version.
@Suite("Next up · menu bar, sidebar and toast")
struct NextUpAroundTheAppTests {
    private let now = Date(timeIntervalSince1970: 1_795_962_720)

    private func entry(_ id: String) -> NextUpEntry {
        NextUpEntry(
            impact: .reach, date: now,
            row: OverviewRowContent(id: id, tone: .neutral, lead: .symbol("circle"), title: id, action: .effect(.reviewPush)), menuDetail: "Open"
        )
    }

    // MARK: - Menu bar

    @Test func theMenuShowsThreeAndCountsAll() {
        let snapshot = NextUpSnapshot(appName: "Alba", entries: (1...8).map { entry("e\($0)") })
        let line = MenuBarNextUpApp(appID: "alba", appName: "Alba", snapshot: snapshot)
        #expect(line.count == 8)
        #expect(line.entries.map(\.id) == ["e1", "e2", "e3"])
        #expect(MenuBarNextUpApp.header(count: 10) == "Next up · 10 things")
        #expect(MenuBarNextUpApp.header(count: 1) == "Next up · 1 thing")
        #expect(MenuBarNextUpApp.accessibilityText(count: 8) == "Atlas, 8 things need you")
    }

    @Test func freeNamesTheAppsItDoesntFollow() {
        #expect(MenuBarNextUpApp.proLine([]) == nil)
        #expect(MenuBarNextUpApp.proLine(["Bruma"]) == "Bruma · Pro")
        #expect(MenuBarNextUpApp.proLine(["Bruma", "Cue", "Lumen", "Tempo"]) == "Bruma, Cue and 2 more · Pro")
    }

    // MARK: - Sidebar

    @Test func theBlockerBadgeWinsOverTheSuggestionCount() {
        let counts = SectionBadgeCounts([.appInformation: 2], blockers: [.appInformation: 4])
        #expect(counts.blockerCount(for: .appInformation) == 4)
        #expect(counts.blockerCount(for: .storePage) == 0)
        #expect(counts.accessibilityText(for: .appInformation) == "App Information, 4 answers block App Review")
    }

    // MARK: - After a push

    private func subtitle(_ locale: String) -> PendingChange {
        PendingChange(
            id: "storePage.app.version.v2.\(locale).subtitle", appID: "app", section: .storePage, group: "",
            title: "\(locale) · Subtitle", oldValue: "a", newValue: "b", requests: []
        )
    }

    @Test func aPushWaitingForAVersionSaysWhenItGoesLive() throws {
        var dates = ChangeLiveDates()
        dates.current["app"] = ChangeLiveDates.Current(versionID: "v2", versionString: "1.2.2", isLive: false)
        let promo = PendingChange(
            // The App Store version's: people see it at once.
            id: "storePage.app.version.v1.en-US.promotionalText", appID: "app", section: .storePage, group: "",
            title: "English (U.S.) · Promotional Text", oldValue: "a", newValue: "b", requests: []
        )
        let pushed = [subtitle("en-US"), subtitle("de-DE"), subtitle("fr-FR"), subtitle("it"), promo, promo]
        let record = PushRecord(date: now.addingTimeInterval(-30), appID: "app", appName: "Alba", title: "", pushed: pushed)
        let toast = try #require(WorkspaceToast.goesLive(appIDs: ["app"], records: [record], liveDates: dates, now: now))
        #expect(toast.message.text == "Pushed 6 changes. 4 go live after 1.2.2’s review.")
        #expect(toast.message.actionTitle == "Show in Activity")
        #expect(toast.action == .showInActivity(record.id))
    }

    @Test func aPushThatsLiveAtOnceKeepsTheUsualToast() {
        let record = PushRecord(date: now.addingTimeInterval(-30), appID: "app", appName: "Alba", title: "", pushed: [subtitle("en-US")])
        #expect(WorkspaceToast.goesLive(appIDs: ["app"], records: [record], liveDates: ChangeLiveDates(), now: now) == nil)
    }

    @Test func anOldPushIsntThisOne() {
        var dates = ChangeLiveDates()
        dates.current["app"] = ChangeLiveDates.Current(versionID: "v2", versionString: "1.2.2", isLive: false)
        let record = PushRecord(date: now.addingTimeInterval(-3600), appID: "app", appName: "Alba", title: "", pushed: [subtitle("en-US")])
        #expect(WorkspaceToast.goesLive(appIDs: ["app"], records: [record], liveDates: dates, now: now) == nil)
    }
}
