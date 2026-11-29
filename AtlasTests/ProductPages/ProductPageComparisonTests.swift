//
//  ProductPageComparisonTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Product Pages · a page against the default page, by Analytics' test")
struct ProductPageComparisonTests {
    private let reference = ProductPageNumbers(impressions: 151_000, pageViews: 8050, downloads: 2550)

    private func page(views: Int, downloads: Int) -> ProductPageNumbers {
        ProductPageNumbers(impressions: views * 10, pageViews: views, downloads: downloads)
    }

    @Test func aRealDifferenceIsAboveOrBelowByItsPoints() throws {
        // Mood tracking: 120 of 470 against 2,550 of 8,050, z −2.8.
        let comparison = try #require(ProductPageComparison(page: page(views: 470, downloads: 120), reference: reference))
        guard case let .below(points) = comparison else {
            Issue.record("Expected below, got \(comparison)")
            return
        }
        #expect((points * 10).rounded() == 61)
    }

    @Test func aBigGapOnFewViewsIsChanceNotAbove() {
        // 2.5 points above on 300 views: the old 1.5-point rule said above.
        let comparison = ProductPageComparison(page: page(views: 300, downloads: 103), reference: reference)
        #expect(comparison == .aboutTheSame)
    }

    @Test func aSmallGapOnManyViewsIsReal() throws {
        // 1.2 points below on 60,000 views: the old rule said about the same.
        let comparison = try #require(ProductPageComparison(page: page(views: 60000, downloads: 18300), reference: reference))
        guard case .below = comparison else {
            Issue.record("Expected below, got \(comparison)")
            return
        }
    }

    @Test func fewerViewsThanAnalyticsMinimumAreTooFew() {
        #expect(ProductPageNumbers.fewestViewsToCompare == AnalyticsStatistics.minimumTotal)
        #expect(ProductPageComparison(page: page(views: 29, downloads: 10), reference: reference) == .tooFewViews(29))
        // Under three downloads, too.
        #expect(ProductPageComparison(page: page(views: 96, downloads: 2), reference: reference) == .tooFewViews(96))
        #expect(ProductPageComparison(page: page(views: 0, downloads: 0), reference: reference) == nil)
    }
}
