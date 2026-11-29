//
//  ProductPageCoverageTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple's by-page report leaves out rows under five people: a page with no
/// numbers says it's under that minimum when the report shows only part of
/// the impressions, and the list says how much it shows.
@MainActor
@Suite("Custom Product Pages · Apple's 5-person minimum")
struct ProductPageCoverageTests {
    private typealias Data = AnalyticsTestData

    private var standard: [EngagementFact] {
        [Data.fact(back: 1, impressions: 837), Data.fact(back: 40, impressions: 5000)]
    }

    private var noPage: [EngagementFact] {
        var fact = Data.fact(back: 1, territory: "", device: "", impressions: 78)
        fact.page = "No page"
        return [fact]
    }

    private let visible = ProductPage(
        id: "p1", name: "Prompts", url: nil, isVisible: true, versions: [ProductPageVersion(id: "v1", number: 1, state: .approved)]
    )

    @Test func aSmallAppsPagesAreMostlyLeftOut() throws {
        let coverage = try #require(ProductPageCoverage.make(pageFacts: noPage, facts: standard))
        // 78 of 837: the older day is outside the 28 days.
        #expect(abs(coverage.share - 78.0 / 837) < 0.0001)
        #expect(coverage.isThresholded)
        #expect(coverage.text == "Apple shows \((78.0 / 837).formatted(.percent.precision(.fractionLength(0)))) of impressions by page: it leaves out rows under five people.")
    }

    @Test func nearlyEverythingByPageIsntThresholded() throws {
        var page = Data.fact(back: 1, territory: "", device: "", impressions: 820)
        page.page = "Default product page"
        let coverage = try #require(ProductPageCoverage.make(pageFacts: [page], facts: standard))
        #expect(!coverage.isThresholded)
        #expect(coverage.text == nil)
        #expect(ProductPageCoverage.make(pageFacts: [], facts: []) == nil)
        // No page rows at all, with impressions: nothing shown by page.
        #expect(ProductPageCoverage.make(pageFacts: [], facts: standard)?.share == 0)
    }

    @Test func aVisiblePageWithoutNumbersIsUnderTheMinimum() {
        #expect(ProductPageNumbersText.noNumbers(for: visible) == "No visits yet")
        #expect(ProductPageNumbersText.noNumbers(for: visible, isThresholded: true) == "Under Apple’s 5-person minimum")
        var hidden = visible
        hidden.isVisible = false
        #expect(ProductPageNumbersText.noNumbers(for: hidden, isThresholded: true) == "Hidden, so nobody sees it")
    }

    @Test func theListKnowsTheCoverage() async {
        let model = await ProductPagesTestModel.make()
        model.setNumbers(from: noPage, standardFacts: standard)
        #expect(model.pageCoverage?.isThresholded == true)
        #expect(model.noNumbersText(for: visible) == "Under Apple’s 5-person minimum")
        model.setNumbers(from: noPage)
        #expect(model.pageCoverage == nil)
        #expect(model.noNumbersText(for: visible) == "No visits yet")
    }
}
