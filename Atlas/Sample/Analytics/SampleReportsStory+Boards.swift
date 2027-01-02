//
//  SampleReportsStory+Boards.swift
//  Atlas
//

import Foundation

extension SampleReportsStory {
    /// Boards 59–62: 1.4 crashes, Mood tracking is deleted twice as often
    /// and PODCAST30 keeps few.
    static var boards: SampleReportsStory {
        SampleReportsStory(
            versions: Versions(
                latest: SampleFacts.nextVersion, previous: SampleFacts.liveVersion,
                released: AnalyticsDay(SampleAnalyticsData.date(month: 11, day: 1))
            ),
            plans: [Plan(name: SampleFacts.monthly, renewing: 1056, ending: 184)],
            pages: [
                Page(trials: 380, converted: 132, lapsed: 190, installs: 2400, deletions: 300),
                Page(
                    name: "Mood tracking", campaign: "spring-mood", trials: 90, converted: 14, lapsed: 58, installs: 400, deletions: 100
                ),
                Page(
                    name: "Sleep & wind-down", campaign: "podcast-sleep", trials: 50, converted: 24, lapsed: 20, installs: 300, deletions: 36
                ),
            ],
            paidStarts: 64,
            offers: [
                Offer(
                    type: "Offer Code", startsAs: "Offer Code Starts", name: "PODCAST30", duration: "1 Month", source: "Web Referrer",
                    campaign: "podcast-sleep", started: 60, paid: 4
                ),
                Offer(type: "Win-back Offer", name: "Come back 50%", duration: "1 Month", started: 45, paid: 18),
                Offer(type: "Promotional Offer", name: "Holiday 2026", duration: "2 Months", started: 30, paid: 0, lastDays: 3),
            ],
            billing: Billing(failed: 83, recovered: 29, lost: 54),
            canceled: [("Turned off auto-renew", 120), ("Price Increase", 8)],
            messages: [
                Message(
                    id: "rm-before-you-go", name: "Before you go", type: "Text message with offer", offer: "50% off 3 months",
                    opened: 190, stayed: 58, saves: [41, 13, 4]
                ),
                Message(id: "rm-miss-you", name: "We’ll miss you", type: "Text message", opened: 122, stayed: 26, saves: [0, 17, 9]),
                Message(type: "No Message", opened: 100, stayed: 10, saves: [0, 10, 0]),
            ]
        )
    }
}
