//
//  SalesSignalConversionTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Conversion is starts per download where App Analytics has downloads, so
/// people a page loses before downloading aren't blamed on the price.
@Suite("SalesSignal · conversion per download")
struct SalesSignalConversionTests {
    @Test func downloadsAreWhatStartsCountAgainst() throws {
        let signal = SalesSignal(pageViews: 1000, starts: 12, downloads: 80)
        #expect(signal.countsDownloads)
        #expect(signal.visitors == 80)
        #expect(try #require(signal.conversion) == 0.15)
    }

    @Test func withoutDownloadsPageViewsStayTheBase() throws {
        let signal = SalesSignal(pageViews: 1000, starts: 12)
        #expect(!signal.countsDownloads)
        #expect(signal.visitors == 1000)
        #expect(try #require(signal.conversion) == 0.012)
        #expect(SalesSignal.zero.conversion == nil)
    }

    /// A country whose page loses most people converts as well as its
    /// neighbours once counted per download: pooling doesn't call it weak.
    @Test func poolingCountsPerDownload() throws {
        let signals: [String: SalesSignal] = [
            "DEU": SalesSignal(pageViews: 2000, starts: 60, downloads: 400),
            "FRA": SalesSignal(pageViews: 2000, starts: 60, downloads: 400),
            "GBR": SalesSignal(pageViews: 2000, starts: 60, downloads: 400),
            "ESP": SalesSignal(pageViews: 6000, starts: 60, downloads: 400),
        ]
        let pooling = ConversionPooling(signals: signals)
        let spain = try #require(pooling.estimate(for: "ESP"))
        let germany = try #require(pooling.estimate(for: "DEU"))
        #expect(abs(spain.rate - germany.rate) < 0.0001)
        #expect(abs(spain.rate - 0.15) < 0.01)
    }

    @Test func theBasisLineSaysDownloadsAndTheRealDays() {
        let withDownloads = SalesSignal(pageViews: 840, starts: 12, downloads: 96)
        #expect(
            PriceRecommender.salesLine(withDownloads, days: 22)
                == "Your sales, last 22 days: 840 page views · 96 downloads · 12 starts · \(PricingText.percent(0.1250)) of downloads"
        )
        let viewsOnly = SalesSignal(pageViews: 4800, starts: 31)
        #expect(
            PriceRecommender.salesLine(viewsOnly, days: 90)
                == "Your sales, last 90 days: \(PricingText.grouped(4800)) page views · 31 starts · \(PricingText.percent(0.0065))"
        )
    }

    @Test func priceTestsCountTheSameVisitors() throws {
        let perDownload = try #require(PriceTestRules.detectablePoints(SalesSignal(pageViews: 4000, starts: 40, downloads: 400)))
        let perView = try #require(PriceTestRules.detectablePoints(SalesSignal(pageViews: 4000, starts: 40)))
        // 10% of 400 downloads is a wider range than 1% of 4,000 views.
        #expect(perDownload > perView)
    }
}
