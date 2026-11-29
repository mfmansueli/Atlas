//
//  LoopComponentsTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// README-DS §18's components: the words, states and counts they draw.
@Suite("Loop components")
struct LoopComponentsTests {
    // MARK: - Badge blocker

    @Test func blockersWinOverThePurpleCount() throws {
        let shown = try #require(CountBadgeTone.shown(blockers: 4, suggestions: 32))
        #expect(shown.count == 4)
        #expect(shown.tone == .blocker)
    }

    @Test func withoutBlockersTheSuggestionsShow() throws {
        let shown = try #require(CountBadgeTone.shown(blockers: 0, suggestions: 3))
        #expect(shown.count == 3)
        #expect(shown.tone == .suggestions)
        #expect(CountBadgeTone.shown(blockers: 0, suggestions: 0) == nil)
    }

    // MARK: - Verdict

    @Test func verdictsSayTheBoardsWords() {
        #expect(Verdict.allCases.map(\.word) == ["Better", "Worse", "Same", "Too early", "Waiting to go live", "Too few", "Waiting"])
    }

    @Test func onlyBetterIsGreenAndWorseIsAmber() {
        #expect(Verdict.better.pillStyle == .ok)
        #expect(Verdict.worse.pillStyle == .warning)
        for verdict in [Verdict.same, .tooEarly, .tooFew] {
            #expect(verdict.pillStyle == .neutral, "\(verdict)")
        }
    }

    @Test func aVerdictReadsWithHowSure() {
        #expect(VerdictPill.accessibilityText(verdict: .better, howSure: .fairlySure) == "Better, Fairly sure")
        #expect(VerdictPill.accessibilityText(verdict: .tooEarly, howSure: nil) == "Too early")
    }

    @Test func aTileReadsLabelValueVerdictAndHowSure() {
        let text = MetricTile.accessibilityText(label: "Trial starts per download", value: "13.2%", verdict: .better, howSure: .sure)
        #expect(text == "Trial starts per download, 13.2%, Better, Sure")
        #expect(MetricTile.accessibilityText(label: "Paid", value: "5.4%", verdict: nil, howSure: nil) == "Paid, 5.4%")
    }

    // MARK: - Next up

    private struct Item: Identifiable {
        let id: Int
    }

    private func groups(_ counts: [Int]) -> [NextUpGroup<Item>] {
        var next = 0
        return counts.enumerated().map { index, count in
            defer { next += count }
            return NextUpGroup(title: "Group \(index)", items: (next..<next + count).map(Item.init))
        }
    }

    @Test func aListShowsSixItemsThenShowMore() {
        let limited = NextUpGroup.limited(groups([1, 1, 7]), to: Metrics.nextUpLimit)
        #expect(NextUpGroup.itemCount(limited.shown) == 6)
        #expect(limited.hiddenCount == 3)
        #expect(limited.shown.map(\.title) == ["Group 0", "Group 1", "Group 2"])
    }

    @Test func groupsPastTheLimitDrop() {
        let limited = NextUpGroup.limited(groups([6, 2]), to: 6)
        #expect(limited.shown.count == 1)
        #expect(limited.hiddenCount == 2)
    }

    @Test func aShortListHidesNothing() {
        let limited = NextUpGroup.limited(groups([2, 1]), to: 6)
        #expect(NextUpGroup.itemCount(limited.shown) == 3)
        #expect(limited.hiddenCount == 0)
    }

    // MARK: - Plan step, found file, diff, pending days

    @Test func planStepsChangeLeadAsTheyMove() {
        #expect(PlanStepState.suggested.leadTone == .ai)
        #expect(PlanStepState.running.leadTone == .ai)
        #expect(PlanStepState.accepted.showsCheck)
        #expect(PlanStepState.done.leadTone == .ok)
        #expect(PlanStepState.dismissed.isDimmed)
        #expect(!PlanStepState.suggested.isDimmed)
    }

    @Test func aFoundFileShowsItsState() {
        #expect(FoundFileState.found.systemImage == "key")
        #expect(FoundFileState.used.systemImage == "checkmark.circle")
        #expect(FoundFileState.missing.systemImage == "folder")
        #expect(FoundFileState.allCases.filter(\.isDone) == [.used])
    }

    @Test func aDiffFileReadsItsLines() {
        let file = DiffFile(path: "OnboardingView.swift", added: 12, removed: 3)
        #expect(file.accessibilityText == "OnboardingView.swift, 12 lines added, 3 removed")
    }

    @Test func theNewestThreeDaysArePending() {
        #expect(ChartPendingHatch.pendingIndices(dayCount: 7) == 4..<7)
        #expect(ChartPendingHatch.pendingIndices(dayCount: 2) == 0..<2)
        #expect(ChartPendingHatch.pendingIndices(dayCount: 0).isEmpty)
    }
}
