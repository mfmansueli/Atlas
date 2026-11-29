//
//  OfferResultsEvaluatorTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Board 101's samples (`DebugOfferResults`) read end to end: the changes
/// Lumen pushed, their windows, the trials card and the table.
@MainActor
@Suite("Offer results: the evaluator")
struct OfferResultsEvaluatorTests {
    private let appID = DebugFixtures.AppID.lumen
    private let today = DebugOfferResults.today

    private func outcome(_ sample: DebugOfferResults.Sample, queued: [PendingChange] = [], state: SalesState = .ready) -> OfferResultsOutcome {
        let changes = OfferResultChanges.make(
            appID: appID, catalog: DebugPricingCatalog.catalog(for: appID), records: DebugOfferResults.records(sample),
            queued: queued, today: today
        )
        return OfferResultsOutcome.make(changes: changes, input: DebugOfferResults.input(sample, salesState: state), today: today)
    }

    @Test("Alba's 0 of 24: a bound, Too few, and weeks to Fairly sure")
    func smallApp() throws {
        let report = try #require(outcome(.small).report)
        let trials = try #require(report.trials)
        #expect(trials.title == "Trials: fewer than 1 in 10 start one")
        #expect(trials.why.hasPrefix("0 of 24 downloads started a trial"))
        let starts = try #require(trials.trialStarts)
        #expect(starts.value == "Under 1 in 10")
        #expect(starts.verdict == .tooFew)
        #expect(starts.howSure == .notVerySure)
        // No offer before the free week: nothing to compare trials with.
        #expect(starts.reading?.before == nil)
        let toPaid = try #require(trials.tiles.first { $0.metric == .trialToPaid })
        #expect(toPaid.value == "—")
        #expect(toPaid.hint == "Starts with the first trial")
        let time = try #require(trials.timeToAnswer)
        #expect(Int(time.downloadsPerWeek.rounded()) == 8)
        #expect(time.text.contains("(about 8 downloads a week)"))
    }

    @Test("The table reads the free week from Nov 6, no offer before")
    func smallAppTable() throws {
        let report = try #require(outcome(.small).report)
        let row = try #require(report.rows.first { $0.metric == .trialStartsPerDownload })
        #expect(row.beforeNote == "no offer before")
        #expect(row.after == OfferFraction(count: 0, total: 24))
        #expect(row.verdict == .tooFew)
        #expect(row.howSure == .notVerySure)
        #expect(row.afterText == "Under 1 in 10")
        #expect(!row.canRestore)
        let change = try #require(report.change(id: row.changeID))
        #expect(change.kind == .introductoryOffer)
        #expect(change.windows?.firstAfter == AnalyticsDay(PricingSampleData.date("2026-11-06")))
    }

    @Test("A price in Review & Push is Waiting, with today's 28 days as before")
    func queuedPriceWaits() throws {
        let report = try #require(outcome(.small, queued: [DebugOfferResults.queuedUSPrice]).report)
        let row = try #require(report.rows.first { report.change(id: $0.changeID)?.isQueued == true })
        #expect(row.verdict == .waiting)
        #expect(row.live == "Not pushed")
        #expect(row.liveNote == "in Review & Push")
        #expect(row.metric == .paidPerDownload)
        #expect(row.before != nil)
        #expect(row.after == nil)
    }

    @Test("The bigger app: the 3-day trial is worse where it matters, first, with Restore… off for offers")
    func bigApp() throws {
        let report = try #require(outcome(.big).report)
        let first = try #require(report.rows.first)
        let change = try #require(report.change(id: first.changeID))
        #expect(change.kind == .introductoryOffer)
        let starts = try #require(report.rows(of: change).first { $0.metric == .trialStartsPerDownload })
        #expect(starts.verdict == .worse)
        let toPaid = try #require(report.rows(of: change).first { $0.metric == .trialToPaid })
        #expect(toPaid.verdict == .better)
        let matters = try #require(report.rows(of: change).first(where: \.isWhatMatters))
        #expect(matters.metric == .paidPerDownload)
        #expect(matters.verdict == .worse)
        // Introductory offers have nothing Atlas can put back.
        #expect(!matters.canRestore)
    }

    @Test("A price pushed Nov 2 is too early on Nov 29: Day 27 of 28")
    func bigAppPriceIsTooEarly() throws {
        let report = try #require(outcome(.big).report)
        let price = try #require(report.changes.first { $0.kind == .price })
        let row = try #require(report.rows(of: price).first)
        #expect(row.verdict == .tooEarly)
        #expect(row.verdictNote == OfferResultsText.day(27))
        #expect(price.territoryCodes == ["US"])
    }

    @Test("Downloads but no offer and no trial: empty")
    func noOfferIsEmpty() {
        #expect(outcome(.noOffer) == .empty)
    }

    @Test("A key that can't read sales lists the changes, unread, with the 403 copy")
    func cantReadSales() {
        guard case let .cantReadSales(report, copy) = outcome(.small, state: .keyCannotRead) else {
            Issue.record("Expected cantReadSales")
            return
        }
        #expect(report.trials == nil)
        #expect(report.rows.count == 1)
        #expect(report.rows.first?.verdict == nil)
        #expect(copy.summary == "This key can’t read sales. Use a key with Admin, Finance or Sales access.")
        #expect(copy.details == "App Store Connect answered 403 for Sales and Trends.")
    }

    @Test("No input: empty without changes, needs data with them")
    func noInput() {
        #expect(OfferResultsOutcome.make(changes: [], input: nil, today: today) == .empty)
        let changes = OfferResultChanges.make(
            appID: appID, catalog: DebugPricingCatalog.catalog(for: appID), records: DebugOfferResults.records(.small), queued: [], today: today
        )
        #expect(OfferResultsOutcome.make(changes: changes, input: nil, today: today) == .needsData)
    }
}
#endif
