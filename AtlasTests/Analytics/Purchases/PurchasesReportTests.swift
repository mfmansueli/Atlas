//
//  PurchasesReportTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple's App Store Purchases report: only what people paid once for, with
/// rows shaped like its Standard file.
@Suite("Analytics · one-time purchases")
struct PurchasesReportTests {
    private static let columns = [
        "Date", "App Name", "App Apple Identifier", "Purchase Type", "Content Name", "Content Apple Identifier", "Payment Method", "Device",
        "Platform Version", "Source Type", "Page Type", "App Download Date", "Pre-Order", "Territory", "Purchases", "Proceeds in USD", "Sales in USD",
        "Paying Users",
    ]

    private static func row(
        _ type: String, _ name: String, _ id: String, source: String = "App Store search", purchases: String, proceeds: String, date: String = "2026-11-05"
    ) -> [String] {
        [
            date, "Lumen Journal", "0450000001", type, name, id, "Credit card", "iPhone", "iOS 27.0", source, "Product page", "", "", "US", purchases,
            proceeds, "9.99", "1",
        ]
    }

    private static func archive(_ rows: [[String]]) -> ReportsArchive {
        let table = DelimitedTable(text: ([columns] + rows).map { $0.joined(separator: "\t") }.joined(separator: "\n"))
        return ReportsTestData.archive([.purchases: AppleReportParser.facts(table, kind: .purchases, appID: "0450000001")])
    }

    private let period = AnalyticsPeriod(ending: AnalyticsTestData.through, length: 28)
    private let products = SoldProducts(oneTime: ["111": "Lifetime"], subscriptions: ["222"])

    @Test func aLifetimeUnlockIsCountedAndASubscriptionIsnt() throws {
        let archive = Self.archive([
            Self.row("In-app purchases", "Lifetime (old name)", "111", purchases: "2", proceeds: "42.48"),
            Self.row("In-app purchases", "Lifetime (old name)", "111", source: "Web referrer", purchases: "1", proceeds: "21.24"),
            Self.row("In-app purchases", "Monthly", "222", purchases: "9", proceeds: "63"),
        ])
        let report = try #require(PurchasesReport.make(archive, period: period, products: products))
        #expect(report.purchases == 3)
        #expect(report.proceeds == Decimal(string: "63.72"))
        #expect(report.products.map(\.name) == ["Lifetime"])
        #expect(report.sources.map(\.name) == ["App Store Search", "Web Referrer"])
        #expect(!report.isPaidApp)
        #expect(report.unknown == 0)
    }

    @Test func refundsComeOffAndAPartialRefundTakesOnlyMoney() throws {
        let archive = Self.archive([
            Self.row("In-app purchases", "Lifetime", "111", purchases: "3", proceeds: "30"),
            Self.row("In-app purchases", "Lifetime", "111", purchases: "-1", proceeds: "-10", date: "2026-11-06"),
            Self.row("In-app purchases", "Lifetime", "111", purchases: "0", proceeds: "-2.5", date: "2026-11-07"),
        ])
        let report = try #require(PurchasesReport.make(archive, period: period, products: products))
        #expect(report.purchases == 2)
        #expect(report.proceeds == Decimal(string: "17.5"))
    }

    @Test func aProductAppStoreConnectNoLongerListsIsntCalledOneTime() throws {
        let archive = Self.archive([
            Self.row("In-app purchases", "Lifetime", "111", purchases: "1", proceeds: "10"),
            Self.row("In-app purchases", "Old plan", "999", purchases: "4", proceeds: "20"),
        ])
        let report = try #require(PurchasesReport.make(archive, period: period, products: products))
        #expect(report.purchases == 1)
        #expect(report.unknown == 4)
    }

    @Test func thePaidAppsPriceNeedsNoProductList() throws {
        let archive = Self.archive([Self.row("App purchase", "Lumen Journal", "0450000001", purchases: "5", proceeds: "17.5")])
        let report = try #require(PurchasesReport.make(archive, period: period, products: nil))
        #expect(report.isPaidApp)
        #expect(!report.hasInAppPurchases)
        #expect(AnalyticsKPI.purchases(report).title == "App purchases")
    }

    @Test func withoutTheProductListInAppPurchasesArentGuessed() {
        let archive = Self.archive([Self.row("In-app purchases", "Lifetime", "111", purchases: "1", proceeds: "10")])
        #expect(PurchasesReport.make(archive, period: period, products: nil) == nil)
        #expect(PurchasesReport.make(archive, period: period, products: SoldProducts(subscriptions: ["222"])) == nil)
    }

    @Test func theNumberShowsOnlyForAnAppThatSoldSomethingOnce() throws {
        let archive = Self.archive([Self.row("In-app purchases", "Lifetime", "111", purchases: "1", proceeds: "21.24")])
        var inputs = AnalyticsKPI.Inputs(sellsSubscriptions: false)
        #expect(AnalyticsKPI.make(inputs).map(\.kind) == [.rating, .crashes])
        inputs.purchases = PurchasesReport.make(archive, period: period, products: products)
        let number = try #require(AnalyticsKPI.make(inputs).first { $0.kind == .purchases })
        #expect(number.title == "One-time purchases")
        // As this Mac writes it ("$21", or "US$ 21" in pt-BR).
        #expect(number.value == AnalyticsText.dollars(21))
        #expect(number.detail == "1 purchase · after Apple’s commission")
        #expect(number.link == nil)
    }
}
