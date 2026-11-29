//
//  ProductPageComparison.swift
//  Atlas
//

import Foundation

/// A page's download rate next to the default page's, by the same test as
/// Analytics (`AnalyticsStatistics.compare`, two groups seen at the same
/// time): above or below only when the difference is real at 90%; too few
/// under `ProductPageNumbers.fewestViewsToCompare` page views or 3
/// downloads.
enum ProductPageComparison: Hashable, Sendable {
    /// The difference could be chance.
    case aboutTheSame
    case above(points: Double)
    case below(points: Double)
    case tooFewViews(Int)

    init?(page: ProductPageNumbers, reference: ProductPageNumbers) {
        guard page.pageViews > 0, page.downloadRate != nil else { return nil }
        guard page.pageViews >= ProductPageNumbers.fewestViewsToCompare else {
            self = .tooFewViews(page.pageViews)
            return
        }
        guard reference.downloadRate != nil else { return nil }
        let comparison = Self.comparison(page: page, reference: reference)
        switch comparison.outcome {
        case .tooFew: self = .tooFewViews(page.pageViews)
        case .same: self = .aboutTheSame
        case .higher, .lower:
            let points = comparison.points ?? 0
            self = points > 0 ? .above(points: points) : .below(points: -points)
        }
    }

    /// The page's downloads per page view against the default page's.
    static func comparison(page: ProductPageNumbers, reference: ProductPageNumbers) -> PeriodComparison {
        AnalyticsStatistics.compare(
            count: page.downloads, total: page.pageViews, previousCount: reference.downloads, previousTotal: reference.pageViews,
            minimumTotal: AnalyticsStatistics.minimumTotal, minimumCount: AnalyticsStatistics.minimumCount
        )
    }

    /// "about the same as default", "2.1 pt above default",
    /// "6.1 pt below default", "96 views is too few to compare"; the row
    /// puts `systemImage` before above and below.
    var text: String {
        switch self {
        case .aboutTheSame: String(localized: "about the same as default")
        case let .above(points): String(localized: "\(Self.points(points)) pt above default")
        case let .below(points): String(localized: "\(Self.points(points)) pt below default")
        case let .tooFewViews(views): String(localized: "\(ProductPageNumbersText.number(views)) views is too few to compare")
        }
    }

    /// The arrow symbol before above and below (README-DS §13).
    var systemImage: String? {
        switch self {
        case .above: "arrowtriangle.up.fill"
        case .below: "arrowtriangle.down.fill"
        case .aboutTheSame, .tooFewViews: nil
        }
    }

    /// The same words for VoiceOver, without the arrows.
    var spoken: String {
        switch self {
        case .aboutTheSame, .tooFewViews: text
        case let .above(points): String(localized: "\(Self.points(points)) points above default")
        case let .below(points): String(localized: "\(Self.points(points)) points below default")
        }
    }

    /// The rate reads as a weak number: there aren't enough views.
    var isTooFew: Bool {
        if case .tooFewViews = self { return true }
        return false
    }

    private static func points(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "en_US_POSIX")))
    }
}
