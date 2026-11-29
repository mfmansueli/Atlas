//
//  TrafficChoicesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the person answered to "Is this you?", kept per app on this Mac.
@Suite("Analytics · traffic choices")
struct TrafficChoicesTests {
    @Test func leaveOutAndIncludeAgain() {
        var choices = TrafficChoices()
        choices.leaveOut("it")
        choices.leaveOut("IT")
        choices.leaveOut("ES")
        #expect(choices.leftOut == ["ES", "IT"])
        choices.includeAgain("it")
        #expect(choices.leftOut == ["ES"])
        #expect(choices.answered == ["ES"])
    }

    @Test func realTrafficIsNeverAskedAgainUntilUndone() {
        var choices = TrafficChoices()
        choices.leaveOut("IT")
        choices.keepIn("IT")
        #expect(choices.leftOut.isEmpty)
        #expect(choices.keptIn == ["IT"])
        #expect(choices.answered.contains("IT"))
        choices.forgetKeptIn("IT")
        #expect(choices.isEmpty)
    }

    @Test func oldSettingsWithoutTrafficStillDecode() throws {
        let decoded = try JSONDecoder().decode(TrafficChoices.self, from: Data(#"{"leftOut":["IT"],"keptIn":[]}"#.utf8))
        #expect(decoded.leftOut == ["IT"])
        let settings = try JSONDecoder().decode(AnalyticsSettings.self, from: JSONEncoder().encode(AnalyticsSettings()))
        #expect(settings.traffic == nil)
    }
}
