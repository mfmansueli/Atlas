//
//  InAppEventFact.swift
//  Atlas
//

import Foundation

/// One day of an in-app event page's numbers, from the same two Apple
/// reports as the funnel. An event's page isn't the product page, so none of
/// this is in the funnel's page views.
struct InAppEventFact: Hashable, Sendable, Codable {
    var day: AnalyticsDay
    /// The event page's name (Apple's Page Title), from the Detailed reports
    /// only; "" in the Standard ones, which don't say which event it was.
    var title = ""
    var pageViews = 0
    /// Taps on Open on the event's page.
    var opens = 0
    /// Taps on Get on the event's page.
    var getTaps = 0
    /// People who asked to be told when it starts, and who took it back.
    var reminders = 0
    var remindersOff = 0
    /// First-time downloads that came from the event's page.
    var downloads = 0
    var redownloads = 0

    private enum CodingKeys: String, CodingKey {
        case day = "d", title = "t", pageViews = "w", opens = "o", getTaps = "g", reminders = "r", remindersOff = "x"
        case downloads = "n", redownloads = "e"
    }

    var hasCounts: Bool {
        pageViews + opens + getTaps + reminders + remindersOff + downloads + redownloads > 0
    }

    mutating func add(_ other: InAppEventFact) {
        pageViews += other.pageViews
        opens += other.opens
        getTaps += other.getTaps
        reminders += other.reminders
        remindersOff += other.remindersOff
        downloads += other.downloads
        redownloads += other.redownloads
    }

    /// The fact without what `kind`'s report counts.
    func cleared(_ kind: EngagementReportKind) -> InAppEventFact {
        var fact = self
        switch kind {
        case .engagement:
            fact.pageViews = 0
            fact.opens = 0
            fact.getTaps = 0
            fact.reminders = 0
            fact.remindersOff = 0
        case .downloads:
            fact.downloads = 0
            fact.redownloads = 0
        }
        return fact
    }

    /// Facts of the same day and event added up, in a stable order.
    static func merged(_ facts: [InAppEventFact]) -> [InAppEventFact] {
        var byKey: [InAppEventFact: InAppEventFact] = [:]
        for fact in facts {
            let key = InAppEventFact(day: fact.day, title: fact.title)
            byKey[key, default: key].add(fact)
        }
        return byKey.values.filter(\.hasCounts).sorted { ($0.day, $0.title) < ($1.day, $1.title) }
    }
}
