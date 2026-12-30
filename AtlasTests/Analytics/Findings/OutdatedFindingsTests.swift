//
//  OutdatedFindingsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// An assistant's finding leaves What to Try once none of its days is in
/// the numbers.
@Suite("Analytics · outdated findings")
struct OutdatedFindingsTests {
    private func finding(_ id: String, daysAgo: Double, from day: Date) -> AnalyticsFinding {
        AnalyticsFinding(
            id: id, source: .assistant("Claude Code"), title: id, why: "", sureness: .sure, surenessDetail: "", action: .retention,
            date: day.addingTimeInterval(-daysAgo * 86400)
        )
    }

    @Test func aFindingLeavesAfterItsTwentyEightDays() {
        let day = Date(timeIntervalSince1970: 1_800_000_000)
        var state = AnalyticsFindingsState()
        state.fromAssistants = [finding("new", daysAgo: 27, from: day), finding("old", daysAgo: 29, from: day)]
        #expect(state.open.map(\.id) == ["new", "old"], "nothing is outdated before the numbers are read")
        state.update(builtIn: [], newestDay: day)
        #expect(state.open.map(\.id) == ["new"])
        #expect(state.fromAssistants.count == 2, "it stays saved")
    }

    @Test func aStateSavedBeforeStillReads() throws {
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(AnalyticsFindingsState())) as? [String: Any])
        object["newestDay"] = nil
        let data = try JSONSerialization.data(withJSONObject: object)
        #expect(try JSONDecoder().decode(AnalyticsFindingsState.self, from: data).newestDay == nil)
    }
}
