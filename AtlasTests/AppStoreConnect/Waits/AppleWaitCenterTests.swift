//
//  AppleWaitCenterTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The sections' reads when Apple asks for fewer requests: they wait, say so
/// after five seconds, and go on by themselves with the open section first.
@MainActor
@Suite("Apple's wait · every section's")
struct AppleWaitCenterTests {
    private let clock = AppleWaitTestClock()
    private var center: AppleWaitCenter { clock.center }
    private let end = AppleWaitTestClock.start + 480

    // MARK: - Saying it

    @Test func aReadThatIsAnsweredNeverSaysAnything() async throws {
        let apple = AppleWaitTestApple()
        apple.refuses = false
        #expect(try await apple.read("reviews", as: .reviews, through: center).value == "reviews")
        #expect(center.visible.isEmpty)
        #expect(!center.isWaiting(.reviews))
    }

    @Test func itSaysSoAfterFiveSecondsAndStopsWithTheAnswer() async throws {
        let apple = AppleWaitTestApple()
        let read = apple.read("reviews", as: .reviews, through: center)
        await clock.settle()
        #expect(center.heldCount == 1)
        #expect(center.isWaiting(.reviews))
        #expect(center.visible.isEmpty, "not before five seconds")
        await clock.move(to: 4.9)
        #expect(center.visible.isEmpty)
        await clock.move(to: 5)
        #expect(center.visible[.reviews]?.until == end)
        #expect(center.visible.count == 1, "a section that asked nothing says nothing")

        apple.refuses = false
        await clock.move(to: 480)
        #expect(try await read.value == "reviews")
        #expect(center.visible.isEmpty)
        #expect(center.heldCount == 0)
    }

    /// Opened while another section waits, a section says why once it went
    /// five seconds without an answer, with the same end.
    @Test func everySectionSaysTheSameTime() async {
        let apple = AppleWaitTestApple()
        let reads = [apple.read("reviews", as: .reviews, through: center)]
        await clock.move(to: 60)
        let later = apple.read("prices", as: .subscriptionPricing, through: center)
        await clock.settle()
        #expect(apple.asked == ["reviews"], "Apple isn't asked while it waits")
        #expect(center.visible[.subscriptionPricing] == nil)
        await clock.move(to: 65)
        #expect(center.visible[.subscriptionPricing] == center.visible[.reviews])
        for read in reads + [later] {
            read.cancel()
        }
    }

    // MARK: - Going on

    @Test func oneReadFindsOutAndTheOpenSectionGoesFirst() async throws {
        let apple = AppleWaitTestApple()
        center.shownSection = { .analytics }
        let first = apple.read("first", as: .reviews, through: center)
        await clock.settle()
        let second = apple.read("second", as: .storePage, through: center)
        await clock.settle()
        let open = apple.read("open", as: .analytics, through: center)
        await clock.move(to: 470)
        #expect(apple.asked == ["first"])

        apple.refuses = false
        await clock.move(to: 480)
        _ = try await (first.value, second.value, open.value)
        #expect(apple.asked == ["first", "open", "first", "second"])
    }

    @Test func refusedAtTheEndItGoesOnWaiting() async throws {
        let apple = AppleWaitTestApple(reported: 2900)
        let reads = ["one", "two"].map { apple.read($0, as: .reviews, through: center) }
        await clock.move(to: 5)
        let wait = try #require(center.visible[.reviews])
        await clock.move(to: 60)
        #expect(apple.asked.count == 2, "only one asked again")
        #expect(center.heldCount == 2)
        #expect(center.visible[.reviews]?.startedAt == wait.startedAt, "the same wait, said without another five seconds")
        for read in reads {
            read.cancel()
        }
    }

    /// Apple counts a rolling hour and doesn't say when: one read looks
    /// every ten minutes, and the time on screen stays.
    @Test func anEstimateIsTriedEveryTenMinutes() async throws {
        let apple = AppleWaitTestApple(until: 3600, isEstimate: true)
        let read = apple.read("reviews", as: .reviews, through: center)
        await clock.move(to: 599)
        #expect(apple.asked.count == 1)
        await clock.move(to: 600)
        #expect(apple.asked.count == 2)
        #expect(center.visible[.reviews]?.until == AppleWaitTestClock.start + 3600)
        apple.refuses = false
        await clock.move(to: 1199)
        #expect(apple.asked.count == 2)
        await clock.move(to: 1200)
        #expect(try await read.value == "reviews")
    }

    @Test func aTimeAppleGaveIsntTriedEarly() async {
        let apple = AppleWaitTestApple(until: 3600)
        let read = apple.read("reviews", as: .reviews, through: center)
        await clock.move(to: 3599)
        #expect(apple.asked.count == 1)
        read.cancel()
    }

    /// With requests left in Apple's own count, a refusal passes in a
    /// minute: three times, as a push takes it, and then it's the hour.
    @Test func withRequestsLeftItWaitsAMinute() async {
        let apple = AppleWaitTestApple(until: 3600, reported: 2900)
        let read = apple.read("reviews", as: .reviews, through: center)
        await clock.move(to: 5)
        #expect(center.visible[.reviews]?.isLong == false)
        #expect(center.visible[.reviews]?.minutes == 1)
        for minute in 1...3 {
            await clock.move(to: TimeInterval(minute) * 60)
            #expect(apple.asked.count == minute + 1)
        }
        #expect(center.visible[.reviews]?.isLong == true)
        read.cancel()
    }

    // MARK: - Ending without an answer

    @Test func anotherErrorIsThrown() async {
        let apple = AppleWaitTestApple()
        let read = apple.read("reviews", as: .reviews, through: center)
        await clock.settle()
        apple.refuses = false
        apple.error = .unauthorized
        await clock.move(to: 480)
        await #expect(throws: AppStoreConnectError.unauthorized) { try await read.value }
        #expect(center.visible.isEmpty)
    }

    @Test func aCancelledReadLeaves() async {
        let apple = AppleWaitTestApple()
        let read = apple.read("reviews", as: .reviews, through: center)
        await clock.move(to: 5)
        #expect(center.visible[.reviews] != nil)
        read.cancel()
        await #expect(throws: CancellationError.self) { try await read.value }
        #expect(center.heldCount == 0)
        #expect(center.visible.isEmpty)
    }

    /// The read that was finding out is cancelled: the next one does.
    @Test func anothersTurnWhenTheFirstIsCancelled() async throws {
        let apple = AppleWaitTestApple()
        let first = apple.read("first", as: .reviews, through: center)
        await clock.settle()
        let second = apple.read("second", as: .storePage, through: center)
        await clock.settle()
        first.cancel()
        await clock.settle()
        apple.refuses = false
        await clock.move(to: 480)
        #expect(try await second.value == "second")
        #expect(apple.asked == ["first", "second"])
    }

    // MARK: - Keys, minutes and who asks again

    @Test func anotherKeyIsntHeldBack() async throws {
        let apple = AppleWaitTestApple()
        let held = apple.read("reviews", as: .reviews, keyID: "ONE", through: center)
        await clock.settle()
        apple.refuses = false
        #expect(try await apple.read("other", as: .storePage, keyID: "TWO", through: center).value == "other")
        #expect(center.heldCount == 1)
        held.cancel()
    }

    /// What someone else was told by Apple counts too: a push, the sidebar.
    @Test func aRefusalElsewhereHoldsTheSectionsBack() async {
        let apple = AppleWaitTestApple()
        center.refused(apple.refusal, keyID: "KEY")
        let read = apple.read("reviews", as: .reviews, through: center)
        await clock.settle()
        #expect(apple.asked.isEmpty)
        #expect(center.heldCount == 1)
        read.cancel()
    }

    @Test func aMinutesLimitIsSaidByWhoWaitsForIt() async throws {
        let url = try #require(URL(string: "https://api.appstoreconnect.apple.com/v1/appInfos/1"))
        let pause = AppleWaitPause(keyID: "KEY", url: url)
        let apple = AppleWaitTestApple()
        apple.refuses = false
        let (answers, answer) = AsyncStream.makeStream(of: Void.self)
        let read = Task {
            try await center.answer(as: .appInformation, keyID: "KEY", url: url, refusal: { apple.refusal }, ask: {
                for await _ in answers {}
                return try apple.answer(to: "information")
            })
        }
        await clock.settle()
        center.pause(pause, for: .seconds(35))
        await clock.move(to: 5)
        #expect(center.visible[.appInformation]?.until == AppleWaitTestClock.start + 35)
        center.ended(pause)
        #expect(center.visible.isEmpty)
        answer.finish()
        #expect(try await read.value == "information")
    }

    @Test func whoAsksAgainItselfWaitsForItsTurn() async throws {
        #expect(try await !center.outlast(as: .analytics, keyID: "KEY"), "nothing waits")
        center.refused(AppleWaitTestApple().refusal, keyID: "KEY")
        let wait = Task { try await center.outlast(as: .analytics, keyID: "KEY") }
        await clock.move(to: 5)
        #expect(center.visible[.analytics]?.until == end)
        await clock.move(to: 480)
        #expect(try await wait.value)
    }
}
