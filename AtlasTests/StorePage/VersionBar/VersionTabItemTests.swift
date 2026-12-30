//
//  VersionTabItemTests.swift
//  AtlasTests
//

import SwiftUI
import Testing
@testable import Atlas

/// What the two version tabs say in every stage, and how the arrows move
/// between them.
@MainActor
@Suite("Version tabs")
struct VersionTabItemTests {
    private typealias Fixtures = StoreVersionFixtures

    private func next(_ context: StoreVersionContext, changes: Int = 0, suggestions: Int = 0) -> VersionTabItem? {
        VersionTabItem.items(for: context, changes: changes, suggestions: suggestions).last
    }

    @Test func theAppStoreTabNamesWhatPeopleSee() {
        let items = VersionTabItem.items(for: Fixtures.liveOnly(), changes: 0, suggestions: 0)
        #expect(items.map(\.tab) == [.live, .next])
        #expect(items[0].title == "On the App Store")
        #expect(items[0].line == "1.3 · what people see")
        #expect(items[0].symbol == "checkmark.circle")
        #expect(items[0].accessibilityText == "On the App Store, 1.3, what people see")
        #expect(items[1].title == "Next Version")
    }

    /// What changed here comes before what waits for it.
    @Test func whileWritingItSaysWhatChangedOrWaits() {
        #expect(next(Fixtures.liveOnly())?.line == "1.4 · nothing changed yet")
        #expect(next(Fixtures.liveOnly(), suggestions: 32)?.line == "1.4 · 32 suggestions")
        #expect(next(Fixtures.liveOnly(), suggestions: 1)?.line == "1.4 · 1 suggestion")
        #expect(next(Fixtures.liveOnly(isStarted: true), changes: 3, suggestions: 32)?.line == "1.4 · 3 changes")
        #expect(next(Fixtures.context(.prepareForSubmission), changes: 1)?.line == "1.4 · 1 change")
        #expect(next(Fixtures.liveOnly(isStarted: true))?.symbol == "doc.text")
    }

    @Test(arguments: [
        (ListingVersionState.waitingForReview, "waiting for Apple", "clock"),
        (.inReview, "Apple is reviewing it", "clock"),
        (.pendingDeveloperRelease, "approved, not out yet", "clock"),
        (.pendingAppleRelease, "approved, not out yet", "clock"),
        (.accepted, "accepted, not out yet", "clock"),
        (.rejected, "Apple rejected it", "doc.text"),
    ])
    func withAppleItSaysWhereItIs(state: ListingVersionState, words: String, symbol: String) {
        let item = next(Fixtures.context(state), changes: 3, suggestions: 32)
        #expect(item?.state == words)
        #expect(item?.symbol == symbol)
        #expect(item?.accessibilityText == "Next Version, 1.4, \(words)")
    }

    @Test func aFirstVersionHasNoTabs() {
        let context = StoreVersionContext(
            appID: Fixtures.appID, platform: "IOS", versions: [Fixtures.version("1.0", .prepareForSubmission, isFirst: true)]
        )
        #expect(VersionTabItem.items(for: context, changes: 2, suggestions: 4).isEmpty)
    }

    // MARK: - The keyboard

    @Test func theArrowsStayOnTheFirstAndTheLast() {
        let tabs: [StoreVersionTab] = [.live, .next]
        #expect(VersionTabs.tab(after: .live, by: 1, in: tabs) == .next)
        #expect(VersionTabs.tab(after: .next, by: 1, in: tabs) == .next)
        #expect(VersionTabs.tab(after: .next, by: -1, in: tabs) == .live)
        #expect(VersionTabs.tab(after: .live, by: -1, in: tabs) == .live)
        #expect(VersionTabs.tab(after: .live, by: 1, in: []) == .live)
    }

    @Test func rightIsTheOneOnTheRightInEveryLanguage() {
        #expect(VersionTabs.step(for: .right, isRightToLeft: false) == 1)
        #expect(VersionTabs.step(for: .left, isRightToLeft: false) == -1)
        #expect(VersionTabs.step(for: .right, isRightToLeft: true) == -1)
        #expect(VersionTabs.step(for: .left, isRightToLeft: true) == 1)
        #expect(VersionTabs.step(for: .down, isRightToLeft: false) == nil)
    }
}
