//
//  DebugPeriodsData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Apple's monthly files for the sample apps.
enum DebugPeriodsData {
    /// Quiet Timer's October: a site and an app each sent somebody every
    /// few days, so no daily file names them.
    static var october: PeriodArchive {
        let first = AnalyticsDay(SampleAnalyticsData.date(month: 10, day: 1))
        func fact(_ source: String, _ referrer: String?, _ views: Int, _ downloads: Int) -> EngagementFact {
            var fact = EngagementFact(day: first, territory: "", source: source, device: "", page: "Default product page", referrer: referrer)
            fact.pageViews = views
            fact.downloads = downloads
            return fact
        }
        let views = [
            fact("App Store Search", nil, 19, 0), fact("Web Referrer", "reddit.com", 31, 0), fact("App Referrer", "Notion", 12, 0),
        ]
        let downloads = [
            fact("App Store Search", nil, 0, 5), fact("Web Referrer", "reddit.com", 0, 14), fact("App Referrer", "Notion", 0, 6),
        ]
        let processing = first.adding(34)
        var archive = PeriodArchive()
        archive.apply(
            PeriodDownload(batches: [
                .engagement("debug-month-views", kind: .engagement, granularity: .monthly, processing: processing, facts: views),
                .engagement("debug-month-downloads", kind: .downloads, granularity: .monthly, processing: processing, facts: downloads),
            ]),
            looking: [.monthly, .weekly], now: SampleAnalyticsData.today
        )
        return archive
    }
}
#endif
