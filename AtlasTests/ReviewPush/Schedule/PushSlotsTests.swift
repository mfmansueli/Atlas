//
//  PushSlotsTests.swift
//  AtlasTests
//

import Foundation
import Synchronization
import Testing
@testable import Atlas

/// A push's shared steps go one at a time per key, and the many similar
/// requests of a change a few at once, the places shared by every change.
@MainActor
@Suite("Push slots")
struct PushSlotsTests {
    /// Counts the operations going at once.
    private final class Gauge: Sendable {
        private let state = Mutex((now: 0, most: 0, started: 0))

        var most: Int { state.withLock { $0.most } }
        var started: Int { state.withLock { $0.started } }

        func measure(for delay: Duration = .milliseconds(15)) async {
            state.withLock { state in
                state.now += 1
                state.started += 1
                state.most = max(state.most, state.now)
            }
            try? await Task.sleep(for: delay)
            state.withLock { $0.now -= 1 }
        }
    }

    private struct Refusal: Error, Equatable {
        var item: Int
    }

    /// `finished` runs in the caller's isolation: a push notes each
    /// response in its main-actor rate tracker there, which trapped when the
    /// group's body ran off the main actor.
    @Test func finishedRunsOnTheCallersActor() async throws {
        let slots = PushSlots()
        let tracker = RequestRateTracker()
        var onMain = 0
        try await slots.forEach(Array(0..<12), key: "prices", width: 4) { item in
            try? await Task.sleep(for: .milliseconds(5))
            return item
        } finished: { _, _ in
            MainActor.assertIsolated()
            tracker.note(nil)
            onMain += 1
        }
        #expect(onMain == 12)
        #expect(tracker.rateLimit.remaining == AppStoreConnectRateLimit.defaultHourlyLimit - 12)
    }

    @Test func oneKeyGoesOneAtATimeAndOthersBesideIt() async {
        let slots = PushSlots()
        let gauge = Gauge()
        let other = Gauge()
        await withTaskGroup(of: Void.self) { group in
            for index in 0..<4 {
                group.addTask {
                    await slots.run("group") { await gauge.measure() }
                }
                group.addTask {
                    await slots.run("draft:\(index)") { await other.measure() }
                }
            }
        }
        #expect(gauge.most == 1)
        #expect(gauge.started == 4)
        #expect(other.most > 1)
        #expect(slots.runningCount("group") == 0)
    }

    @Test func aStepThatFailsGivesItsPlaceToTheNext() async {
        let slots = PushSlots()
        do {
            try await slots.run("group") { throw Refusal(item: 1) }
            Issue.record("Expected the refusal")
        } catch {
            #expect(error as? Refusal == Refusal(item: 1))
        }
        let value = await slots.run("group") { 7 }
        #expect(value == 7)
        #expect(slots.runningCount("group") == 0)
    }

    @Test func manyRequestsGoAFewAtOnce() async throws {
        let slots = PushSlots()
        let gauge = Gauge()
        var finished: [Int] = []
        try await slots.forEach(Array(0..<30), key: "prices", width: 4) { item in
            await gauge.measure()
            return item * 2
        } finished: { item, output in
            #expect(output == item * 2)
            finished.append(item)
        }
        #expect(gauge.most == 4)
        #expect(finished.sorted() == Array(0..<30))
        #expect(slots.runningCount("prices") == 0)
    }

    @Test func theDefaultWidthIsThePushs() async throws {
        let slots = PushSlots()
        let gauge = Gauge()
        try await slots.forEach(Array(0..<40), key: "prices") { _ in await gauge.measure() } finished: { _, _ in }
        #expect(gauge.most == PushSchedule.concurrentRequests)
    }

    @Test func afterAFailureNothingElseStartsAndTheErrorIsThrown() async {
        let slots = PushSlots()
        let gauge = Gauge()
        var finished = 0
        do {
            try await slots.forEach(Array(0..<50), key: "prices", width: 2) { item in
                await gauge.measure(for: .milliseconds(5))
                if item == 3 { throw Refusal(item: 3) }
            } finished: { _, _ in
                finished += 1
            }
            Issue.record("Expected the refusal")
        } catch {
            #expect(error as? Refusal == Refusal(item: 3))
        }
        // The one beside it finishes; nothing after starts.
        #expect(gauge.started <= 5)
        #expect(finished == gauge.started - 1)
        #expect(slots.runningCount("prices") == 0)
    }

    /// What the push shows of each country: on its way, there, or refused.
    @Test func eachItemIsHeardOfAsItStartsAndFails() async {
        let slots = PushSlots()
        var started: [Int] = []
        var finished: [Int] = []
        var failed: [Int] = []
        do {
            try await slots.forEach(Array(0..<20), key: "prices", width: 2) { item in
                try? await Task.sleep(for: .milliseconds(3))
                if item == 3 { throw Refusal(item: 3) }
            } finished: { item, _ in
                finished.append(item)
            } starting: { item in
                MainActor.assertIsolated()
                started.append(item)
            } failed: { item, error in
                #expect(error as? Refusal == Refusal(item: item))
                failed.append(item)
            }
            Issue.record("Expected the refusal")
        } catch {
            #expect(error as? Refusal == Refusal(item: 3))
        }
        #expect(failed == [3])
        #expect(Set(started) == Set(finished + failed))
    }

    /// Two subscriptions' prices share the push's places.
    @Test func changesFanningOutTogetherShareThePlaces() async {
        let slots = PushSlots()
        let gauge = Gauge()
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<2 {
                group.addTask {
                    try? await slots.forEach(Array(0..<12), key: "prices", width: 3) { _ in await gauge.measure() } finished: { _, _ in }
                }
            }
        }
        #expect(gauge.most == 3)
        #expect(gauge.started == 24)
    }
}
