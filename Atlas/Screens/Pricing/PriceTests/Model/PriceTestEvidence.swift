//
//  PriceTestEvidence.swift
//  Atlas
//

import Foundation

/// A finished price test as HowSure reads it: a measured change for the
/// countries in it, so their suggestions can be Sure, and an inferred one
/// for the rest of its region, which stays Fairly sure
/// (`PriceConfidenceRule`).
struct PriceTestEvidence: Hashable, Sendable {
    var region: TerritoryRegion
    var endedOn: Date
    /// The test countries' 28 days before and during.
    var before: SalesSignal
    var during: SalesSignal
    /// The effect against the comparison, in points, with its 90% range.
    var points: Double
    var low: Double
    var high: Double
    /// The countries that paid the test price (alpha-3); empty when not
    /// known.
    var testedTerritoryIDs: Set<String> = []
    /// Read for a country of the region that wasn't in the test: its result
    /// is a likely one there, not a measured one.
    var isInferred = false

    var excludesZero: Bool { low > 0 || high < 0 }

    var effect: PriorChangeEffect {
        PriorChangeEffect(before: before, after: during, points: points, low: low, high: high)
    }

    init(
        region: TerritoryRegion, endedOn: Date, before: SalesSignal, during: SalesSignal, points: Double, low: Double, high: Double,
        testedTerritoryIDs: Set<String> = []
    ) {
        self.region = region
        self.endedOn = endedOn
        self.before = before
        self.during = during
        self.points = points
        self.low = low
        self.high = high
        self.testedTerritoryIDs = testedTerritoryIDs
    }

    /// A test with its 28 days read; nil before.
    init?(_ test: PriceTest) {
        guard let result = test.result, let endsOn = test.endsOn else { return nil }
        self.init(
            region: test.region, endedOn: endsOn, before: result.windows.testBefore, during: result.windows.testDuring,
            points: result.points, low: result.low, high: result.high, testedTerritoryIDs: test.territoryIDs
        )
    }

    /// The evidence as `territoryID` reads it: inferred when the test is
    /// known not to have included it.
    func read(for territoryID: String) -> PriceTestEvidence {
        var evidence = self
        evidence.isInferred = !testedTerritoryIDs.isEmpty && !testedTerritoryIDs.contains(territoryID)
        return evidence
    }
}
