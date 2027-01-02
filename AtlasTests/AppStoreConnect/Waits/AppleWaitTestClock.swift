//
//  AppleWaitTestClock.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// The time a test's waits go by: it moves only when the test moves it, and
/// nobody sleeps.
@MainActor
final class AppleWaitTestClock {
    nonisolated static let start = Date(timeIntervalSince1970: 1_798_000_000)

    /// What the center reads. Its own object: a read a test cancelled can
    /// end after the test and its clock are gone.
    @MainActor
    private final class Time {
        var now = start
    }

    private let time = Time()
    /// A center on this clock.
    let center: AppleWaitCenter

    var now: Date { time.now }

    init() {
        center = AppleWaitCenter(now: { [time] in time.now }, sleep: { _ in try await Task.sleep(for: .seconds(3600)) })
    }

    /// Moves to `seconds` after the start and lets what was due happen.
    /// What a test began just before begins first, at the time it was.
    func move(to seconds: TimeInterval) async {
        await settle()
        time.now = Self.start + seconds
        center.update()
        await settle()
    }

    /// Lets the reads run as far as they get.
    func settle() async {
        for _ in 0..<50 {
            await Task.yield()
        }
    }
}
