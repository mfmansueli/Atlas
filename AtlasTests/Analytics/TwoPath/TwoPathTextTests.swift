//
//  TwoPathTextTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The words of the cells: "1 in N", bounds, page-view fractions.
@Suite("Analytics · two paths' words")
struct TwoPathTextTests {
    @Test func oneInAndPercent() {
        #expect(TwoPathText.oneIn(14.0 / 812.0) == 58)
        #expect(TwoPathText.oneIn(0) == nil)
        #expect(TwoPathText.percent(0.1) == "10%")
        #expect(TwoPathText.under(0.21).hasPrefix("Under 1 in "))
        #expect(TwoPathText.denominator(0.21) == "4")
        #expect(TwoPathText.denominator(1.0 / 230.0) == "230")
    }

    @Test func pageViewHints() {
        #expect(TwoPathRateCell.pageViewHint(downloads: 2, pageViews: 3) == "Too few: 2 of 3 page views")
        #expect(TwoPathRateCell.pageViewHint(downloads: 0, pageViews: 0) == nil)
        #expect(TwoPathRateCell.make(downloads: 0, impressions: 0, pageViews: 0, pageDownloads: 0) == .none)
        #expect(TwoPathRateCell.make(downloads: 1, impressions: 25, pageViews: 4, pageDownloads: 1).isTooFew)
        // Days that don't say which downloads opened the page: no share.
        let unknown = TwoPathRateCell.make(downloads: 11, impressions: 0, pageViews: 24, pageDownloads: nil)
        #expect(unknown.text == "No impressions")
        #expect(unknown.hint == nil)
        #expect(TwoPathRateCell.notARate(sourcesWithout: 1).hint == "Not a rate: 1 source has no impressions")
    }
}
