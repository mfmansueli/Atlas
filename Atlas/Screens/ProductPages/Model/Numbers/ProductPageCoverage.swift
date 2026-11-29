//
//  ProductPageCoverage.swift
//  Atlas
//

import Foundation

/// How much of the app's impressions Apple shows by page. Only the
/// Detailed reports name the page, and they leave out rows under five
/// people and add noise of about ±2; the Standard ones count everyone. A
/// small app's pages can be missing even though people saw them.
struct ProductPageCoverage: Hashable, Sendable {
    /// Under this share, Apple is leaving rows out: the noise alone moves a
    /// few percent.
    static let fullShare = 0.95

    /// The Detailed reports' impressions out of the Standard ones', 0…1.
    var share: Double

    /// Apple left rows out, so a page without numbers may still have had
    /// visitors.
    var isThresholded: Bool { share < Self.fullShare }

    /// "Apple shows 9% of impressions by page." nil when it shows nearly all.
    var text: String? {
        guard isThresholded else { return nil }
        let percent = share.formatted(.percent.precision(.fractionLength(0)))
        return String(
            localized: "Apple shows \(percent) of impressions by page: it leaves out rows under five people.",
            comment: "kind:hint · Custom Product Pages"
        )
    }

    /// Over the same 28 days as the pages' numbers (the Standard report's
    /// newest when no page has any); nil without Standard impressions.
    static func make(pageFacts: [EngagementFact], facts: [EngagementFact]) -> ProductPageCoverage? {
        guard let last = pageFacts.map(\.day).max() ?? facts.map(\.day).max() else { return nil }
        let period = AnalyticsPeriod(ending: last, length: ProductPageNumbers.days)
        let standard = facts.filter { period.contains($0.day) }.reduce(0) { $0 + $1.impressions }
        guard standard > 0 else { return nil }
        let detailed = pageFacts.filter { period.contains($0.day) }.reduce(0) { $0 + $1.impressions }
        return ProductPageCoverage(share: min(1, Double(detailed) / Double(standard)))
    }
}
