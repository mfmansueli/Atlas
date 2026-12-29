//
//  ResultsNextUpSourceTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// A change that made things worse is a row with the way back; anything
/// else stays in Analytics → After Changes.
@Suite("Next up · results")
struct ResultsNextUpSourceTests {
    private var context: NextUpContext {
        NextUpContext(appID: "app", appName: "Alba", primaryLocale: "en-US", now: ResultsDebugData.now)
    }

    @Test func worseScreenshotsOfferTheOldOnes() throws {
        let entry = try #require(ResultsNextUpSource(results: [ResultsDebugData.screenshotsWorse]).entries(in: context).first)
        #expect(entry.title == "Go back to the old screenshots")
        #expect(entry.row.line == "Half as many people open the page now")
        let detail = try #require(entry.row.detail)
        #expect(detail.why?.contains("14% of people who saw Alba in search opened its page. Now 7% do.") == true)
        #expect(detail.actionTitle == "Restore…")
        #expect(detail.action == .restore(ResultsDebugData.screenshotsChange.id))
        #expect(entry.impact == .reach)
    }

    @Test func nothingToDecideIsNoRow() {
        var kept = ResultsDebugData.screenshotsWorse
        kept.canRestore = false
        #expect(ResultsNextUpSource(results: [kept, ResultsDebugData.priceEarly]).entries(in: context).isEmpty)
    }
}
#endif
