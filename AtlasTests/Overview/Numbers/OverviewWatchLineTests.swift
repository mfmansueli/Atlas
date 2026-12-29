//
//  OverviewWatchLineTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// README-DS §19: one line says what Atlas still measures, and nothing
/// once it has its last reading.
@Suite("Overview · what Atlas is checking")
struct OverviewWatchLineTests {
    private typealias Data = ResultsDebugData

    @Test func oneChangeIsNamedAndManyAreCounted() {
        #expect(OverviewWatchLine.text([Data.screenshotsWorse]) == "Atlas is still checking how the new screenshots did.")
        var other = Data.screenshotsWorse
        other.change.id = "other"
        #expect(OverviewWatchLine.text([Data.screenshotsWorse, other]) == "Atlas is checking how your last 2 changes did.")
    }

    @Test func aFinishedReadingOrAPriceSaysNothing() {
        #expect(OverviewWatchLine.text([]) == nil)
        #expect(OverviewWatchLine.text([Data.screenshotsFinal]) == nil)
        #expect(OverviewWatchLine.text([Data.priceEarly]) == nil, "prices are measured in Pricing")
    }
}
#endif
