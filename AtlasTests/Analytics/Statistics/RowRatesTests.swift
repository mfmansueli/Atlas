//
//  RowRatesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Analytics · rows against the rest, tested together")
struct RowRatesTests {
    @Test func benjaminiHochbergAdjustsForTheOthersTested() throws {
        let adjusted = AnalyticsStatistics.benjaminiHochberg(["a": 0.01, "b": 0.04, "c": 0.03, "d": 0.5])
        #expect(try abs(#require(adjusted["a"]) - 0.04) < 0.000_1)
        #expect(try abs(#require(adjusted["b"]) - 0.0533) < 0.000_1)
        #expect(try abs(#require(adjusted["c"]) - 0.0533) < 0.000_1)
        #expect(try abs(#require(adjusted["d"]) - 0.5) < 0.000_1)
        #expect(AnalyticsStatistics.benjaminiHochberg([String: Double]()).isEmpty)
    }

    @Test func oneRowBetterByChanceAmongTenIsntCalledBetter() {
        // 40 of 100 among nine rows of 30 of 100: alone, it would be better.
        let rows: [(count: Int?, total: Int?)] = [(40, 100)] + Array(repeating: (30, 100), count: 9)
        #expect(AnalyticsStatistics.rate(count: 40, total: 100, average: 0.3).measured?.standing == .better)
        let rates = AnalyticsStatistics.rowRates(rows, all: (310, 1000))
        #expect(rates[0].measured?.standing == .same)
        #expect(rates[0].measured?.howSure == .notVerySure)
        #expect(rates.allSatisfy { $0.measured?.standing == .same })
    }

    @Test func aClearlyWorseRowStaysWorse() {
        let rows: [(count: Int?, total: Int?)] = [(5, 100)] + Array(repeating: (30, 100), count: 9)
        let rates = AnalyticsStatistics.rowRates(rows, all: (275, 1000))
        #expect(rates[0].measured?.standing == .worse)
        #expect(rates[0].measured?.howSure == .sure)
        #expect(rates[0].measured.flatMap(\.reference).map { ($0 * 100).rounded() } == 30)
    }

    @Test func aBigRowIsComparedWithTheRestNotWithItself() {
        // 900 of 3,000 next to 20 of 100: the app's average is mostly the
        // big row, so against it the big row would be "about average".
        #expect(AnalyticsStatistics.rate(count: 900, total: 3000, average: 920.0 / 3100).measured?.standing == .same)
        let rates = AnalyticsStatistics.rowRates([(900, 3000), (20, 100)], all: (920, 3100))
        #expect(rates[0].measured?.standing == .better)
        #expect(rates[0].measured?.reference == 0.2)
        #expect(rates[1].measured?.standing == .worse)
    }

    @Test func rowsWithoutARateOrARestKeepNoStanding() {
        let rates = AnalyticsStatistics.rowRates([(1, 40), (nil, nil), (300, 1000)], all: (301, 1040))
        #expect(rates[0] == .tooFew(count: 1, total: 40))
        #expect(rates[1] == .missing)
        // Its rest is 1 of 40: few, so tested exactly, and clearly higher.
        #expect(rates[2].measured?.standing == .better)
        // Without the whole app's counts there's nothing to compare with.
        #expect(AnalyticsStatistics.rowRates([(300, 1000)], all: (nil, nil))[0].measured?.standing == nil)
    }

    @Test func theRateDetailNamesTheRest() {
        let rates = AnalyticsStatistics.rowRates([(5, 100), (300, 1000)], all: (305, 1100))
        let detail = rates[0].detail(averageName: "Lumen", average: 305.0 / 1100)
        #expect(detail.contains("The rest of Lumen: \(AnalyticsText.percent(0.3))."))
        #expect(detail.contains("Worse than average"))
        #expect(detail.contains("How sure: Sure"))
    }
}
