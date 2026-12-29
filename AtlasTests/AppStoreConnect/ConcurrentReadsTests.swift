//
//  ConcurrentReadsTests.swift
//  AtlasTests
//

import Foundation
import Synchronization
import Testing
@testable import Atlas

/// Several reads a few at once: the answers keep the items' order, and the
/// first error stops the rest.
@MainActor
@Suite("ConcurrentReads")
struct ConcurrentReadsTests {
    private struct Failure: Error {}

    @Test func theAnswersKeepTheItemsOrder() async throws {
        let going = Mutex((now: 0, most: 0))
        var arrived: Set<Int> = []
        let doubled = try await ConcurrentReads.map(Array(0..<20), width: 4) { item in
            going.withLock { $0.now += 1; $0.most = max($0.most, $0.now) }
            // The first ones take longest.
            try? await Task.sleep(for: .milliseconds(20 - item))
            going.withLock { $0.now -= 1 }
            return item * 2
        } arrived: { item, output in
            MainActor.assertIsolated()
            #expect(output == item * 2)
            arrived.insert(item)
        }
        #expect(doubled == (0..<20).map { $0 * 2 })
        #expect(arrived.count == 20)
        #expect(going.withLock { $0.most } == 4)
    }

    @Test func theFirstErrorStopsTheRest() async {
        let started = Mutex(0)
        await #expect(throws: Failure.self) {
            try await ConcurrentReads.map(Array(0..<50), width: 2) { item in
                started.withLock { $0 += 1 }
                if item == 1 { throw Failure() }
                try await Task.sleep(for: .milliseconds(5))
            }
        }
        #expect(started.withLock { $0 } < 50)
    }

    @Test func nothingToReadReadsNothing() async throws {
        let none = try await ConcurrentReads.map([Int]()) { $0 }
        #expect(none.isEmpty)
    }
}
