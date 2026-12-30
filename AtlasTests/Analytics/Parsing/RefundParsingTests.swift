//
//  RefundParsingTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Refund lines of the Subscriber report (1_3), shaped like Apple's sample.
@Suite("Analytics · refunds")
struct RefundParsingTests {
    private static let columns = [
        "Event Date", "App Apple ID", "Subscription Name", "Subscription Apple ID", "Customer Price", "Developer Proceeds", "Proceeds Currency",
        "Device", "Country", "Refund", "Units",
    ]

    /// A row: customer price, proceeds, refund and units.
    private static func row(_ price: String, _ proceeds: String, refund: String = "", units: String = "1") -> [String] {
        ["2026-11-09", "0450000001", "Monthly", "0450000002", price, proceeds, "USD", "iPhone", "US", refund, units]
    }

    private static func fact(_ rows: [[String]]) throws -> SubscriberFact {
        let table = DelimitedTable(text: ([columns] + rows).map { $0.joined(separator: "\t") }.joined(separator: "\n"))
        let facts = SalesReportParser.subscribers(table, fallbackDay: AnalyticsDay(number: 20767))
        #expect(facts.count == 1)
        return try #require(facts.first)
    }

    @Test func aChargeCountsOnceWithItsProceeds() throws {
        let fact = try Self.fact([Self.row("9.99", "7")])
        #expect(fact.charges == 1)
        #expect(fact.refunds == 0)
        #expect(fact.proceeds == 7)
    }

    /// Apple's sample row: a refund's price is negative while its proceeds
    /// are written without a sign.
    @Test func aNegativePriceIsARefundWhateverTheProceedsSay() throws {
        let fact = try Self.fact([Self.row("29.99", "21"), Self.row("-1.67", "1.17", refund: "Yes")])
        #expect(fact.charges == 1)
        #expect(fact.refunds == 1)
        #expect(fact.proceeds == Decimal(string: "19.83"))
    }

    @Test func aPartialRefundHasNoUnits() throws {
        let fact = try Self.fact([Self.row("9.99", "7"), Self.row("-4", "-2.8", refund: "Yes", units: "0")])
        #expect(fact.refunds == 1)
        #expect(fact.proceeds == Decimal(string: "4.2"))
    }

    /// "Refunds with a positive customer price imply a refund reversal."
    @Test func aRefundAppleTookBackIsMoneyNotACharge() throws {
        let fact = try Self.fact([Self.row("-9.99", "-7", refund: "Yes"), Self.row("9.99", "7", refund: "Yes")])
        #expect(fact.charges == 0)
        #expect(fact.refunds == 1)
        #expect(fact.proceeds == 0)
    }
}
