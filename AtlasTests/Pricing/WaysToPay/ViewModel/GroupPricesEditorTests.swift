//
//  GroupPricesEditorTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Setting up and changing "Lower price for groups".
@MainActor
@Suite("Group prices editor")
struct GroupPricesEditorTests {
    private typealias Fixtures = WaysToPayFixtures

    private let reader = FakeWaysToPayReader()
    /// 9 in the evening of December 29 in GMT.
    private let today = Date(timeIntervalSince1970: 1_798_578_000)

    private func editor(_ ways: WaysToPay = Fixtures.ways(), queued: GroupPricesDraft? = nil) async -> GroupPricesEditor {
        let editor = GroupPricesEditor(
            product: Fixtures.yearly, ways: ways, reader: reader, queued: queued, today: { today },
            ladders: { ids in ids.reduce(into: [:]) { $0[$1] = Fixtures.ladder($1) } }
        )
        await editor.load()
        return editor
    }

    /// Set Up… starts with steps from 2, 10 and 50, in the United States.
    @Test func itStartsWithStepsToChange() async {
        let editor = await editor()
        #expect(editor.territoryID == "USA")
        #expect(editor.steps.map(\.fromSeats) == [2, 10, 50])
        #expect(editor.steps.map(\.price) == ["35.99", "31.99", "27.99"].map(Fixtures.money))
        #expect(editor.canAdd)
        #expect(editor.exampleSteps?.count == 3)
    }

    @Test func addAStepGoesOnFromTheLast() async {
        let editor = await editor()
        editor.addStep()
        #expect(editor.steps.last?.fromSeats == 100)
        #expect(editor.steps.last?.price == Fixtures.money("23.99"))
        #expect(!editor.canAddStep)
        editor.addStep()
        #expect(editor.steps.count == 4)
        #expect(editor.problemText == nil)
    }

    @Test func whatAppleRefusesIsSaidWhileTyping() async {
        let editor = await editor()
        editor.setPrice(Fixtures.money("36.99"), of: editor.steps[1].id)
        #expect(editor.problem?.stepID == editor.steps[1].id)
        #expect(editor.problemText == "Each step has to cost less than the one before. Set it under $35.99.")
        #expect(!editor.canAdd)
        editor.setPrice(Fixtures.money("31.50"), of: editor.steps[1].id)
        #expect(editor.problemText == "Apple has no price of $31.50. The closest is $31.99.")
        editor.settlePrice(of: editor.steps[1].id)
        #expect(editor.steps[1].price == Fixtures.money("31.99"))
        editor.setSeats(2, of: editor.steps[1].id)
        #expect(editor.problem?.kind == .notMoreSeats(2))
    }

    @Test func theRangesFollowTheSeats() async {
        let editor = await editor()
        #expect(ranges(editor) == ["2 to 9", "10 to 49", "50 or more"])
        editor.setSeats(20, of: editor.steps[1].id)
        #expect(ranges(editor) == ["2 to 19", "20 to 49", "50 or more"])
        editor.setSeats(nil, of: editor.steps[1].id)
        #expect(ranges(editor) == ["2 to 49", "—", "50 or more"])
    }

    private func ranges(_ editor: GroupPricesEditor) -> [String] {
        editor.steps.map { editor.range(of: $0) }
    }

    @Test func aFirstSetNeedsAStep() async {
        let editor = await editor()
        for step in editor.steps { editor.remove(step.id) }
        #expect(editor.problemText == "Add a step to give groups a lower price.")
        #expect(!editor.canAdd)
        #expect(!editor.isRemoval)
    }

    // MARK: - What's on

    /// Without steps Apple needs two days: neither right away nor tomorrow.
    @Test func removingEveryStepNeedsTwoDays() async throws {
        let editor = await editor(Fixtures.ways(steps: Fixtures.everySteps))
        #expect(!editor.hasChanges)
        #expect(editor.fewestDays == 1)
        for step in editor.steps { editor.remove(step.id) }
        #expect(editor.isRemoval)
        #expect(editor.canAdd)
        #expect(editor.fewestDays == 2)
        let day = try #require(editor.startDay)
        #expect(day >= "2026-12-31")
        let draft = try #require(await editor.draft())
        #expect(draft.isRemoval)
        #expect(draft.countries.keys.sorted() == ["DEU", "GBR", "JPN", "SGP", "USA"])
        #expect(reader.reads.isEmpty)
    }

    @Test func theOtherCountriesFollow() async throws {
        reader.groups = ["DEU": EqualizedGroupPrice(firstPointID: "DEU-39.99", points: [2: "DEU-34.99", 10: "DEU-30.99", 50: "DEU-26.99"])]
        let editor = await editor()
        let draft = try #require(await editor.draft())
        #expect(reader.reads == ["groups USA-39.99 USA-35.99,USA-31.99,USA-27.99"])
        #expect(draft.countries["DEU"]?.map(\.price) == ["34.99", "30.99", "26.99"].map(Fixtures.money))
        #expect(draft.countries["GBR"]?.map(\.price) == ["31.99", "27.99", "24.99"].map(Fixtures.money))
        #expect(draft.countries.count == 5)
    }

    @Test func aFailureKeepsTheCardOpen() async {
        let editor = await editor()
        reader.error = AppStoreConnectError.server(statusCode: 500, code: nil, detail: nil)
        #expect(await editor.draft() == nil)
        #expect(editor.failure?.summary.hasPrefix("The other countries’ prices didn’t load.") == true)
        #expect(!editor.isFilling)
    }

    /// Change Country…: today's steps there, or the ones set so far.
    @Test func anotherCountryShowsItsOwnSteps() async {
        let live = await editor(Fixtures.ways(steps: Fixtures.everySteps))
        await live.changeTerritory("GBR")
        #expect(live.territoryID == "GBR")
        #expect(live.steps.map(\.price) == ["30.99", "27.99"].map(Fixtures.money))
        #expect(!live.hasChanges)

        let new = await editor()
        await new.changeTerritory("DEU")
        #expect(new.steps.map(\.fromSeats) == [2, 10, 50])
        #expect(new.steps.map(\.price) == ["35.99", "31.99", "27.99"].map(Fixtures.money))
    }

    @Test func aQueuedChangeOpensAsItWasSet() async {
        let queued = GroupPricesDraft(territoryID: "USA", countries: ["USA": [Fixtures.american[0]]], startDay: "2027-01-15")
        let editor = await editor(Fixtures.ways(steps: Fixtures.everySteps), queued: queued)
        #expect(editor.steps.map(\.fromSeats) == [2])
        #expect(editor.startDay == "2027-01-15")
        #expect(editor.canAdd)
    }
}
