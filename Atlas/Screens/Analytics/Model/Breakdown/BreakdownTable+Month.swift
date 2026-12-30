//
//  BreakdownTable+Month.swift
//  Atlas
//

import Foundation

/// Break It Down by product page, referrer or campaign, from Apple's
/// monthly file when the daily ones lose most of the people.
extension BreakdownTable {
    /// A month older than this says little about the days shown.
    static let monthIsRecentDays = 62

    /// What names a row of `dimension`; nil for a row that names none.
    static func detailedName(_ fact: EngagementFact, _ dimension: BreakdownDimension) -> String? {
        switch dimension {
        case .campaign: fact.campaign
        case .referrer: fact.referrer
        default: fact.page.isEmpty || fact.page == "No page" ? nil : fact.page
        }
    }

    /// The month (or, before the first one, the week) to show instead of
    /// the chosen days: when the daily files hold under half of the people
    /// Apple's own month has for these rows. Every daily file leaves out
    /// groups under 5 people, so a site that sends one a day is in none.
    static func periodInstead(_ dataset: AnalyticsDataset, dimension: BreakdownDimension) -> PeriodNumbers? {
        guard dimension.isDetailedOnly, let numbers = dataset.periods.newest(.monthly) ?? dataset.periods.newest(.weekly) else { return nil }
        if let through = dataset.through, through.number - numbers.period.last.number > monthIsRecentDays { return nil }
        let inPeriod = people(numbers.pageFacts, dimension: dimension)
        guard inPeriod > 0 else { return nil }
        let inDays = people(dataset.pages.filter { numbers.period.contains($0.day) }, dimension: dimension)
        return inDays * 2 < inPeriod ? numbers : nil
    }

    /// Page views and downloads the rows name, without the default page's:
    /// it's in every daily file.
    private static func people(_ facts: [EngagementFact], dimension: BreakdownDimension) -> Int {
        facts.reduce(0) { sum, fact in
            guard let name = detailedName(fact, dimension), name != ProductPageNumbers.defaultPageName else { return sum }
            return sum + fact.pageViews + fact.downloads
        }
    }

    /// Said over the table and to assistants: which month, and why.
    var insteadText: String? {
        instead.map { numbers in
            String(
                localized: "Showing \(numbers.name): too few people came each day for Apple’s daily files.",
                comment: "kind:hint · Break It Down, a month or week from Apple's own file"
            )
        }
    }

    /// The footer's first sentence for a month.
    static func insteadFooter(_ numbers: PeriodNumbers) -> String {
        String(
            localized: "\(numbers.name) from Apple’s own file. Each number is within about 4 of the real one.",
            comment: "kind:description · Break It Down, a month or week from Apple's own file"
        )
    }
}
