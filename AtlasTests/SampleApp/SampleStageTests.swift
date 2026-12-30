//
//  SampleStageTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// While the Sample App is open its dates move with today, and what an
/// assistant would have written comes from the sample.
@Suite("Sample App · stage", .sampleStage)
struct SampleStageTests {
    private let day = Date(timeIntervalSince1970: 1_798_632_000) // Dec 30, 2026, 12:00 UTC

    @Test func closedTheBoardsDatesStay() {
        #expect(!SampleStage.isOpen)
        #expect(SampleStage.date(SampleStage.boardDay, writtenOn: SampleStage.boardDay) == SampleStage.boardDay)
        #expect(SampleStage.client == "Claude Code")
    }

    @Test func openEveryDateIsAsFarFromTodayAsItWas() throws {
        SampleStage.open(on: day)
        let calendar = Calendar.gmtGregorian
        let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: SampleStage.boardDay))
        let moved = SampleStage.date(yesterday, writtenOn: SampleStage.boardDay)
        #expect(calendar.isDate(moved, inSameDayAs: day.addingTimeInterval(-86400)))
        #expect(SampleStage.client == SampleStage.origin)
        #expect(SampleStage.isOrigin(SampleStage.client))
        SampleStage.close()
        #expect(SampleStage.date(yesterday, writtenOn: SampleStage.boardDay) == yesterday)
    }
}
