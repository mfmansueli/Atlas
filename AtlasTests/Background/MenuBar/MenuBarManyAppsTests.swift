//
//  MenuBarManyAppsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Many apps in the menu bar's menu (board 103): each thing is listed once,
/// the most urgent app comes first and the apps with nothing share a line.
@Suite("Menu bar menu · many apps")
struct MenuBarManyAppsTests {
    private func entry(_ id: String, _ impact: NextUpImpact = .reach) -> NextUpEntry {
        NextUpEntry(
            id: id, impact: impact, date: Date(timeIntervalSince1970: 0), tone: .neutral, systemImage: "circle", title: id, why: nil,
            action: NextUpAction(title: "Open", style: .secondary, effect: .reviewPush), menuDetail: "Open"
        )
    }

    private func app(_ id: String, _ entries: [NextUpEntry]) -> MenuBarNextUpApp {
        MenuBarNextUpApp(appID: id, appName: id.capitalized, snapshot: NextUpSnapshot(appName: id.capitalized, entries: entries))
    }

    private func need(_ id: String, app: String, topic: NextUpTopic?) -> BackgroundNeed {
        BackgroundNeed(id: id, title: id, detail: "", destination: .version(appID: app), topic: topic)
    }

    // MARK: - Once each

    @Test func aNeedNextUpListsIsntRepeated() {
        let snapshot = MenuBarSnapshot(
            needs: [need("blocked-alba", app: "alba", topic: .blocker), need("approved-alba", app: "alba", topic: nil)],
            checkLine: "", nextUp: [app("alba", [entry("blocker.1.2.2", .blocksAppReview)])]
        )
        #expect(snapshot.shownNeeds.map(\.id) == ["approved-alba"])
        // The icon still counts what waits.
        #expect(snapshot.state == .needsYou)
    }

    /// Past the first three items it's behind Show N More, and still there.
    @Test func whatNextUpKeepsBehindShowMoreCountsAsListed() {
        let entries = [entry("a"), entry("b"), entry("c"), entry("reviews.replies")]
        let snapshot = MenuBarSnapshot(
            needs: [need("reviews-alba", app: "alba", topic: .reviewReplies)], checkLine: "", nextUp: [app("alba", entries)]
        )
        #expect(snapshot.shownNeeds.isEmpty)
    }

    /// On Free the other apps have no Next up, so their lines stay.
    @Test func aNeedOfAnotherAppOrTopicStays() {
        let snapshot = MenuBarSnapshot(
            needs: [need("blocked-bruma", app: "bruma", topic: .blocker), need("findings-alba", app: "alba", topic: .findings)],
            checkLine: "", nextUp: [app("alba", [entry("blocker.1.2.2", .blocksAppReview)])]
        )
        #expect(snapshot.shownNeeds.map(\.id) == ["blocked-bruma", "findings-alba"])
    }

    @Test func topicsKnowTheirItems() {
        #expect(NextUpTopic.blocker.covers(entryID: "blocker.1.2.2"))
        #expect(NextUpTopic.reviewReplies.covers(entryID: "reviews.replies"))
        #expect(NextUpTopic.findings.covers(entryID: "finding.keywords"))
        #expect(NextUpTopic.suggestions.covers(entryID: "suggestions.locale.pt-BR"))
        #expect(NextUpTopic.suggestions.covers(entryID: "section.screenshots"))
        #expect(!NextUpTopic.suggestions.covers(entryID: "waiting.changes"))
    }

    @Test func theNeedsThatNextUpAlsoListsHaveATopic() {
        let facts = BackgroundAppFacts(appID: "1", appName: "Alba", openSuggestions: 2, approvedVersion: "2.4", reviewReplies: 6, newFindings: 1)
        let needs = BackgroundNeedsBuilder.needs(for: [facts], namesApps: true)
        #expect(needs.map(\.topic) == [nil, .reviewReplies, .findings, .suggestions])
    }

    // MARK: - Apps

    @Test func theMostUrgentAppComesFirst() {
        let apps = [
            app("bruma", [entry("x", .reach)]), app("cue", []), app("alba", [entry("blocker.1", .blocksAppReview), entry("y", .polish)]),
            app("tempo", [entry("z", .reach)]), app("pace", [entry("w", .revenue)]),
        ]
        #expect(MenuBarNextUpApp.byUrgency(apps).map(\.appID) == ["alba", "pace", "bruma", "tempo"])
    }

    @Test func anAppSaysWhatsBehindShowMoreAndWhetherItBlocks() {
        let alba = app("alba", [entry("blocker.1", .blocksAppReview), entry("b"), entry("c"), entry("d"), entry("e")])
        #expect(alba.hiddenCount == 2)
        #expect(alba.blocksAppReview)
        #expect(alba.accessibilityText == "Alba, 5 things, the first blocks App Review")
        let bruma = app("bruma", [entry("b")])
        #expect(bruma.hiddenCount == 0)
        #expect(bruma.accessibilityText == "Bruma, 1 thing")
    }

    @Test func theAppsWithNothingShareALine() {
        #expect(MenuBarNextUpApp.idleLine([], isEveryApp: false) == nil)
        #expect(MenuBarNextUpApp.idleLine(["Cue"], isEveryApp: false) == "Cue: nothing needs you")
        #expect(MenuBarNextUpApp.idleLine(["Cue", "Lumen", "Pace", "Tempo"], isEveryApp: false) == "Cue, Lumen and 2 more: nothing needs you")
        #expect(MenuBarNextUpApp.idleLine(["Cue", "Lumen"], isEveryApp: true) == "Nothing needs you")
    }

    /// "Nothing needs you" never shows under lines that do.
    @Test func anEmptyNextUpHidesWhileSomethingElseWaits() {
        var snapshot = MenuBarSnapshot(checkLine: "", nextUp: [app("alba", [])])
        #expect(snapshot.showsNextUp)
        snapshot.needs = [need("approved-alba", app: "alba", topic: nil)]
        #expect(!snapshot.showsNextUp)
        snapshot.nextUp = []
        #expect(!snapshot.showsNextUp)
    }
}
