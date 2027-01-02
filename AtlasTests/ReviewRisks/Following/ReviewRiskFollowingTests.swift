//
//  ReviewRiskFollowingTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The center makes an app's last report again when Review & Push changes:
/// from what the last check read, without asking Apple, one run at a time.
@MainActor
@Suite("App Review risks · following Review & Push", .timeLimit(.minutes(2)))
struct ReviewRiskFollowingTests {
    private let fixtures = ReviewRiskFollowingFixtures()
    private var center: ReviewRiskCenter { fixtures.center }

    // MARK: - Without asking Apple

    @Test func aTextWrittenTakesTheRiskAwayWithoutARequest() async throws {
        await fixtures.check()
        #expect(fixtures.saysGermanIsEmpty)
        let read = fixtures.time
        let requests = fixtures.requests

        fixtures.time += 300
        try fixtures.changes.upsert(fixtures.whatsNew())
        fixtures.follow()
        #expect(center.checking.contains(fixtures.app.id), "the old report is known to be out of date")
        try await fixtures.finish()

        #expect(!fixtures.saysGermanIsEmpty)
        #expect(fixtures.requests == requests)
        #expect(fixtures.report?.checkedAt == read, "Apple was read then, not now")
        #expect(fixtures.report?.updatedAt == fixtures.time)
    }

    @Test func undoBringsTheRiskBack() async throws {
        await fixtures.check()
        let requests = fixtures.requests
        let change = try fixtures.whatsNew()
        fixtures.changes.upsert(change)
        fixtures.follow()
        try await fixtures.finish()
        #expect(!fixtures.saysGermanIsEmpty)

        fixtures.changes.discard(id: change.id)
        fixtures.follow()
        try await fixtures.finish()
        #expect(fixtures.saysGermanIsEmpty)
        #expect(fixtures.requests == requests)
    }

    @Test func twelveQuickChangesAreOneRun() async throws {
        await fixtures.check()
        let requests = fixtures.requests
        fixtures.holdsQueue = true
        for number in 1...12 {
            try fixtures.changes.upsert(fixtures.whatsNew("\(ReviewRiskFollowingFixtures.germanText) (\(number))"))
            fixtures.follow()
            try await ReviewRiskFollowingFixtures.until { fixtures.settles == 1 }
        }
        fixtures.holdsQueue = false
        try await fixtures.finish()
        #expect(fixtures.settles == 1, "the last one is in the same run as the first")
        #expect(!fixtures.saysGermanIsEmpty)
        #expect(fixtures.requests == requests)
    }

    @Test func whatWasUndoneBeforeItSettledChangesNothing() async throws {
        await fixtures.check()
        let report = fixtures.report
        fixtures.time += 300
        fixtures.holdsQueue = true
        let change = try fixtures.whatsNew()
        fixtures.changes.upsert(change)
        fixtures.follow()
        fixtures.changes.discard(id: change.id)
        fixtures.holdsQueue = false
        try await fixtures.finish()
        #expect(fixtures.report == report)
    }

    /// An assistant asks right after a change: a fresh report isn't enough.
    @Test func askingAfterAChangeChecksItWithoutReadingAgain() async throws {
        await fixtures.check()
        let requests = fixtures.requests
        try fixtures.changes.upsert(fixtures.whatsNew())
        let report = await fixtures.check(refresh: false)
        #expect(!report.risks.contains { $0.id == ReviewRiskFollowingFixtures.emptyGerman })
        #expect(fixtures.requests == requests)
    }

    // MARK: - One at a time

    /// The check started before the change, and ends after it.
    @Test func aCheckThatStartedBeforeAChangeCountsIt() async throws {
        fixtures.holdsReads = true
        let checking = Task { await fixtures.check() }
        try await ReviewRiskFollowingFixtures.until { fixtures.startedReads == 1 }
        try fixtures.changes.upsert(fixtures.whatsNew())
        fixtures.follow()
        fixtures.holdsReads = false
        _ = await checking.value
        #expect(!fixtures.saysGermanIsEmpty)
        #expect(fixtures.startedReads == 1)
    }

    @Test func aChangeWhileTheChecksRunIsCheckedNext() async throws {
        let change = try fixtures.whatsNew()
        fixtures.whileChecking = { [changes = fixtures.changes] in changes.upsert(change) }
        await fixtures.check()
        #expect(!fixtures.saysGermanIsEmpty)
        #expect(!center.isBehind(fixtures.app.id, stamp: fixtures.loader.queueStamp(for: fixtures.app.id)))
        #expect(fixtures.startedReads == 1)
    }

    @Test func refreshDuringAReadReadsAgainNotTwiceAtOnce() async throws {
        fixtures.holdsReads = true
        let checking = Task { await fixtures.check() }
        try await ReviewRiskFollowingFixtures.until { fixtures.startedReads == 1 }
        fixtures.pushGerman()
        center.forgetReads()
        fixtures.holdsReads = false
        _ = await checking.value
        #expect(!fixtures.saysGermanIsEmpty, "the first read had the text from before")
        #expect(fixtures.startedReads == 2)
        #expect(fixtures.mostReadsAtOnce == 1)
    }

    @Test func twoWhoAskShareOneRead() async throws {
        fixtures.holdsReads = true
        let first = Task { await fixtures.check() }
        let second = Task { await fixtures.check() }
        try await ReviewRiskFollowingFixtures.until { fixtures.startedReads == 1 }
        fixtures.holdsReads = false
        #expect(await first.value == second.value)
        #expect(fixtures.startedReads == 1)
    }

    // MARK: - Reading again

    @Test func refreshReadsAgain() async throws {
        await fixtures.check()
        fixtures.time += 60
        fixtures.pushGerman()
        center.forgetReads()
        #expect(center.isBehind(fixtures.app.id, stamp: fixtures.loader.queueStamp(for: fixtures.app.id)))
        fixtures.follow()
        try await fixtures.finish()
        #expect(!fixtures.saysGermanIsEmpty)
        #expect(fixtures.report?.checkedAt == fixtures.time)
        #expect(fixtures.startedReads == 2)
    }

    /// Atlas just opened: the report is saved, what it was made from isn't.
    @Test func aSavedReportTakesOneReadForSeveralChanges() async throws {
        center.load(
            ReviewRiskReport(
                appID: fixtures.app.id, appName: fixtures.app.name, checkedAt: fixtures.time,
                risks: [ReviewRiskTestData.risk(.whatsNew, subject: "whatsNew.de-DE.empty")], notChecked: []
            ),
            for: fixtures.app.id
        )
        #expect(fixtures.saysGermanIsEmpty)
        fixtures.holdsQueue = true
        for field in [ListingField.whatsNew, .promotionalText, .keywords] {
            try fixtures.changes.upsert(fixtures.change(field, in: .german, to: ReviewRiskFollowingFixtures.germanText))
            fixtures.follow()
        }
        fixtures.holdsQueue = false
        try await fixtures.finish()
        #expect(!fixtures.saysGermanIsEmpty)
        #expect(fixtures.startedReads == 1)
    }

    @Test func anAppNeverCheckedWaitsForItsFirstCheck() throws {
        try fixtures.changes.upsert(fixtures.whatsNew())
        fixtures.follow()
        #expect(center.checking.isEmpty)
    }

    /// Another app than the open one, with nothing kept.
    @Test func anAppThatMayNotReadStaysOutOfDate() async throws {
        await fixtures.check()
        center.forgetReads()
        let requests = fixtures.requests
        try fixtures.changes.upsert(fixtures.whatsNew())
        fixtures.follow(mayRead: false)
        #expect(center.checking.isEmpty)
        #expect(fixtures.requests == requests)
        #expect(center.isBehind(fixtures.app.id, stamp: fixtures.loader.queueStamp(for: fixtures.app.id)))
    }

    /// The pushed texts leave the queue before Apple is read again.
    @Test func nothingIsCheckedWhileAPushTakesTheChangesOut() async throws {
        let change = try fixtures.whatsNew()
        fixtures.changes.upsert(change)
        await fixtures.check()
        #expect(!fixtures.saysGermanIsEmpty)
        fixtures.changes.isPushing = true
        fixtures.changes.remove(pushed: change.id)
        fixtures.follow()
        try await fixtures.finish()
        #expect(!fixtures.saysGermanIsEmpty)
    }

    // MARK: - When Apple can't be read

    @Test func followingKeepsTheLastReportWhenAppleCantBeRead() async throws {
        await fixtures.check()
        let report = fixtures.report
        fixtures.time += 60
        center.forgetReads()
        fixtures.storePage.error = AppStoreConnectError.server(statusCode: 503, detail: nil)
        let reads = fixtures.startedReads
        fixtures.follow()
        try await fixtures.finish()
        #expect(fixtures.report == report)
        #expect(fixtures.startedReads == reads, "without the store page nothing else is asked")
        #expect(center.isBehind(fixtures.app.id, stamp: fixtures.loader.queueStamp(for: fixtures.app.id)))
    }

    @Test func whoAsksHearsWhatCouldntBeRead() async {
        fixtures.storePage.error = AppStoreConnectError.server(statusCode: 503, detail: nil)
        let report = await fixtures.check()
        #expect(report.notChecked.contains { $0.check == .whatsNew })
    }

    // MARK: - The person's and the assistants' words

    @Test func wordsAndGapsOutliveARun() async throws {
        await fixtures.check()
        let gaps = fixtures.report?.notChecked.map(\.check) ?? []
        #expect(gaps.contains(.signInWithApple) && gaps.contains(.purposeStrings) && gaps.contains(.accountDeletion), "no project folder")
        let confirmed = ReviewRiskTestData.risk(.accountDeletion, tool: nil)
        center.report(confirmed, for: fixtures.app.id)
        center.clear(
            ReviewRiskVerdict(check: .signInWithApple, riskID: "signInWithApple:app", author: "Claude Code", evidence: "no SDK", date: fixtures.time),
            for: fixtures.app.id
        )
        center.dismiss(ReviewRiskFollowingFixtures.emptyGerman, for: fixtures.app.id)

        try fixtures.changes.upsert(fixtures.change(.promotionalText, in: .german, to: "Wochenrückblicke sind da."))
        fixtures.follow()
        try await fixtures.finish()

        let report = try #require(fixtures.report)
        #expect(!fixtures.saysGermanIsEmpty)
        #expect(report.dismissedCount == 1)
        #expect(report.risks.contains(confirmed))
        #expect(!report.notChecked.contains { $0.check == .signInWithApple || $0.check == .accountDeletion })
        #expect(report.notChecked.contains { $0.check == .purposeStrings })
    }

    @Test func aWordSaidWhileTheChecksRunIsKept() async {
        let confirmed = ReviewRiskTestData.risk(.accountDeletion, tool: nil)
        fixtures.whileChecking = { [center, app = fixtures.app] in center.report(confirmed, for: app.id) }
        await fixtures.check()
        #expect(fixtures.report?.risks.contains(confirmed) == true)
    }

    // MARK: - Start Over

    @Test func startOverStopsWhatWasUnderWay() async throws {
        fixtures.holdsReads = true
        let checking = Task { await fixtures.check() }
        try await ReviewRiskFollowingFixtures.until { fixtures.startedReads == 1 }
        _ = center.takeOut(fixtures.app.id)
        fixtures.holdsReads = false
        _ = await checking.value
        #expect(center.entry(for: fixtures.app.id).lastReport == nil)
        #expect(center.checking.isEmpty)
    }
}
#endif
