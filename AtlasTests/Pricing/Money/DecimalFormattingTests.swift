//
//  DecimalFormattingTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Decimal formatting and PricingText")
struct DecimalFormattingTests {
    private let decimal = Locale.autoupdatingCurrent.decimalSeparator ?? "."

    private func money(_ text: String) -> Decimal {
        PricingFixtures.money(text)
    }

    @Test func roundsHalfAwayFromZero() {
        #expect(money("2.345").rounded(scale: 2) == money("2.35"))
        #expect(money("-2.345").rounded(scale: 2) == money("-2.35"))
        #expect(money("2.344").rounded(scale: 2) == money("2.34"))
        #expect(money("2.349").rounded(scale: 2, mode: .down) == money("2.34"))
    }

    @Test func fixedPadsAndTrimmedDropsZeros() {
        #expect(money("0.5").fixed(2) == "0.50")
        #expect(money("5").fixed(1) == "5.0")
        #expect(money("0.8").fixed(3) == "0.800")
        #expect(money("0.800").trimmed(maxPlaces: 3) == "0\(decimal)8")
        #expect(money("1.000").trimmed(maxPlaces: 3) == "1")
        #expect(money("0.976").trimmed(maxPlaces: 2) == "0\(decimal)98")
    }

    /// Statistics are written by the person's region (README-DS §9); only
    /// `fixed`, under the prices, always has a dot.
    @Test func textUsesTheRegionsSeparatorAndKeepsItsPlaces() {
        #expect(money("0.5").text(2) == "0\(decimal)50")
        #expect(money("2.345").text(2) == "2\(decimal)35")
        #expect(money("1049").text(1) == "1049\(decimal)0")
    }

    @Test func percentTextIsTheShareTimesAHundred() {
        #expect(money("0.3").percentText == "30")
        #expect(money("0.325").percentText == "32\(decimal)5")
        #expect(money("1.5").percentText == "150")
    }

    @Test func exactDoublesReadThroughTheirShortestDescription() {
        #expect(Decimal(exactly: 0.85) == money("0.85"))
        #expect(Decimal(exactly: 5.5) == money("5.5"))
        #expect(Decimal(exactly: 0.95).doubleValue == 0.95)
    }

    @Test func groupedAndPercent() {
        #expect(PricingText.grouped(4800) == 4800.formatted())
        #expect(PricingText.grouped(21400) == AnalyticsText.count(21400))
        #expect(PricingText.percent(31.0 / 4800) == 0.0065.formatted(.percent.precision(.fractionLength(2))))
        #expect(PricingText.percent(512.0 / 21400) == 0.0239.formatted(.percent.precision(.fractionLength(2))))
        #expect(PricingText.percent(0.5, places: 0) == 0.5.formatted(.percent.precision(.fractionLength(0))))
    }

    @Test func ratiosRoundHalvesUp() {
        #expect(PricingText.ratio(money("1.9996")) == "2\(decimal)0×")
        #expect(PricingText.ratio(money("1.25")) == "1\(decimal)3×")
        #expect(PricingText.ratio(1) == "1\(decimal)0×")
    }

    @Test func signedPercentUsesATrueMinus() {
        #expect(PricingText.signedPercent(-50) == "−50%")
        #expect(PricingText.signedPercent(18) == "+18%")
        #expect(PricingText.signedPercent(0) == "0%")
    }

    @Test func datesAreWrittenInGMT() {
        let style = Date.FormatStyle(date: .abbreviated, time: .omitted, timeZone: .gmt)
        let july = PricingSampleData.date("2026-07-14")
        #expect(PricingText.date(july) == july.formatted(style))
        #expect(PricingText.date(july).contains("14") && PricingText.date(july).contains("2026"))
        #expect(PriceTestText.shortDate(july) == AnalyticsText.day(july), "One way to write a day without its year")
        #expect(WaysToPayText.shortDay("2026-07-14") == AnalyticsText.day(july))
    }

    @Test func exchangeRatesConvertToDollars() {
        let rates = ExchangeRates.approximate
        #expect(rates.dollars(55, currency: "BRL") == 10)
        #expect(rates.dollars(money("39.99"), currency: "USD") == money("39.99"))
        #expect(rates.dollars(10, currency: "XXX") == nil)
    }
}
