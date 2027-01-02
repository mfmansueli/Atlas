//
//  SampleReportsStory.swift
//  Atlas
//

import Foundation

/// What Lumen's newer reports tell. The boards' is fixed: 1.4 is out and
/// crashes. The Sample App's is counted from its own downloads and sales,
/// so no report says more than they do: 1.3 is the version out, and its
/// pages, offers and retention message are the ones the other sections show.
struct SampleReportsStory {
    /// Who came through a product page, over the last 28 days.
    struct Page {
        /// "" for the default page, as in Apple's reports.
        var name = ""
        var pageType = "Product page"
        var campaign = ""
        var trials = 0
        var converted = 0
        var lapsed = 0
        var installs = 0
        var deletions = 0
    }

    struct Offer {
        var type: String
        var startsAs = "Paid Offer Starts"
        var name: String
        var duration: String
        var source = "App Store Search"
        var campaign = ""
        var started: Int
        /// How many paid the full price afterwards.
        var paid: Int
        /// Only in the last few days, when it's that new.
        var lastDays: Int?
    }

    /// A retention message's counts: saves by type are offer, don't cancel
    /// and switch plan.
    struct Message {
        var id = ""
        var name = ""
        var type: String
        var offer = ""
        var opened: Int
        var stayed: Int
        var saves: [Int]
    }

    struct Plan {
        var name: String
        /// Its part of the subscription events.
        var share = 1.0
        /// Active subscriptions that renew, and that don't.
        var renewing: Int
        var ending: Int
    }

    /// The two newest versions, and the day the newest came out.
    struct Versions {
        var latest: String
        var previous: String
        var released: AnalyticsDay

        func current(on day: AnalyticsDay) -> String { day >= released ? latest : previous }
    }

    /// Charges that failed, the ones paid again and the ones lost.
    struct Billing {
        var failed: Int
        var recovered: Int
        var lost: Int
    }

    var versions: Versions
    var plans: [Plan]
    var pages: [Page]
    /// Started at the full price, without an offer.
    var paidStarts = 0
    var offers: [Offer]
    var billing: Billing
    /// Paid subscriptions canceled, by Apple's reason.
    var canceled: [(reason: String, count: Int)]
    var messages: [Message]

    /// The 28 days the reports cover.
    static var window: AnalyticsPeriod { AnalyticsPeriod(ending: SampleAnalyticsData.through, length: 28) }
}
