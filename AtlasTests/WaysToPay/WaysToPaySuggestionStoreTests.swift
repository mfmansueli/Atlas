//
//  WaysToPaySuggestionStoreTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The assistants' ideas for Ways to Pay: one per card, kept on this Mac.
@MainActor
@Suite("Ways to Pay suggestions")
struct WaysToPaySuggestionStoreTests {
    private typealias Fixtures = WaysToPayFixtures

    private func suggestion(_ way: WayToPay, id: String = "a", productID: String = "year") -> WaysToPaySuggestion {
        WaysToPaySuggestion(
            id: id, productID: productID, way: way, territoryID: way == .monthly ? "DEU" : "USA",
            monthlyPrice: way == .monthly ? Fixtures.money("3.99") : nil,
            steps: way == .groups ? [.init(fromSeats: 2, price: Fixtures.money("35.99")), .init(fromSeats: 10, price: Fixtures.money("31.99"))] : [],
            title: "Offer it in 3 countries", why: "Most people leave before month 4.", source: "Claude Code",
            receivedAt: Date(timeIntervalSince1970: 1_798_578_000)
        )
    }

    @Test func aNewIdeaTakesTheOldOnesPlace() {
        let store = WaysToPaySuggestionStore()
        store.add(suggestion(.monthly), for: "app")
        store.add(suggestion(.monthly, id: "b"), for: "app")
        store.add(suggestion(.groups, id: "c"), for: "app")
        #expect(store.suggestions(for: "app").map(\.id) == ["b", "c"])
        #expect(store.suggestion(for: "app", productID: "year", way: .monthly)?.id == "b")
        #expect(store.suggestion(for: "app", productID: "month", way: .monthly) == nil)
        #expect(store.suggestions(for: "other").isEmpty)
        #expect(store.remove(from: "app") { $0.way == .monthly } == 1)
        #expect(store.suggestions(for: "app").map(\.id) == ["c"])
    }

    /// One whose card has a change waiting isn't there to decide on.
    @Test func whatWaitsInReviewAndPushDoesntCount() throws {
        let store = WaysToPaySuggestionStore()
        store.add(suggestion(.monthly), for: "app")
        store.add(suggestion(.groups, id: "b"), for: "app")
        let queue = ChangeQueue()
        #expect(store.openCount(for: "app", changes: queue) == 2)
        try queue.upsert(#require(Fixtures.factory(Fixtures.ways()).monthly(Fixtures.monthlyDraft)))
        #expect(store.openCount(for: "app", changes: queue) == 1)
    }

    @Test func theyAreKeptOnThisMac() {
        let folder = FileManager.default.temporaryDirectory.appending(path: "ways-to-pay-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let kept = suggestion(.groups)
        WaysToPaySuggestionStore(directory: folder).add(kept, for: "app")
        #expect(WaysToPaySuggestionStore(directory: folder).suggestions(for: "app") == [kept])
    }

    // MARK: - Words

    @Test func theValueSaysWhatPeopleWouldPay() {
        #expect(suggestion(.monthly).valueText == "Also 3,99 € a month in Germany, and Apple’s automatic prices elsewhere")
        var some = suggestion(.monthly)
        some.territoryIDs = ["DEU", "GBR"]
        #expect(some.valueText == "Also 3,99 € a month in Germany, in 2 countries")
        #expect(suggestion(.groups).valueText == "$35.99 from 2 seats, $31.99 from 10 seats in the United States")
    }

    @Test func nowSaysWhatPeoplePayToday() {
        #expect(suggestion(.monthly).nowText(Fixtures.ways()) == "Only all at once")
        #expect(suggestion(.monthly).nowText(Fixtures.ways(monthly: Fixtures.plan)) == "3,99 € a month in Germany, in 3 countries")
        #expect(suggestion(.groups).nowText(nil) == "Every seat costs the same")
        #expect(suggestion(.groups).nowText(Fixtures.ways(steps: Fixtures.everySteps)) == suggestion(.groups).valueText)
    }
}
