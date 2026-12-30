//
//  MCPAppTagCheckTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Which reasons are about performance, which Apple gives no data for.
@Suite("App Tag reasons")
struct MCPAppTagCheckTests {
    @Test(arguments: [
        "Lumen has no meditations, so people who tap this tag won’t find what they expect.",
        "The sleep timer went away in 1.3: Lumen/Player.swift:40.",
        "Nothing in the app reads a mood any more.",
    ])
    func whatTheAppDoesIsFine(reason: String) {
        #expect(!MCPAppTagCheck.isAboutPerformance(reason, tag: "Meditation"))
    }

    @Test(arguments: [
        "This tag performs worse than the others.", "Low impressions from this tag.", "It hurts conversion.", "It ranks below the rest.",
        "It brings less traffic.", "It isn’t popular.", "Its click-through is low.", "Hiding it gets more downloads.", "It gets 12% fewer visits.",
    ])
    func numbersAppleDoesntGiveArent(reason: String) {
        #expect(MCPAppTagCheck.isAboutPerformance(reason, tag: "Meditation"))
    }

    @Test func aTagsOwnNameDoesntCount() {
        #expect(!MCPAppTagCheck.isAboutPerformance("Nothing here is Performance Tracking.", tag: "Performance Tracking"))
        #expect(MCPAppTagCheck.isAboutPerformance("Nothing here is Performance Tracking.", tag: "Meditation"))
    }
}
