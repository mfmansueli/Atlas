//
//  NextUpSnapshot.swift
//  Atlas
//

import Foundation

/// Next up for one app as it is now (board 97): its items ranked, the
/// groups the list shows, and the words around them.
struct NextUpSnapshot: Hashable, Sendable {
    var appName: String
    /// Ranked: by impact, newest first inside each.
    var entries: [NextUpEntry]

    var count: Int { entries.count }
    var isEmpty: Bool { entries.isEmpty }

    /// One group per impact level that has items, in order.
    var groups: [NextUpGroup<NextUpEntry>] {
        NextUpImpact.allCases.compactMap { impact in
            let items = entries.filter { $0.impact == impact }
            return items.isEmpty ? nil : NextUpGroup(title: impact.title, items: items)
        }
    }

    /// "8 things for Alba · the first one blocks App Review".
    var summary: String {
        let things = count == 1
            ? String(localized: "1 thing for \(appName)", comment: "kind:section-summary · Next up, before “ · the first one…”")
            : String(localized: "\(count) things for \(appName)", comment: "kind:section-summary · Next up, before “ · the first one…”")
        guard entries.first?.impact == .blocksAppReview else { return things }
        let first = String(localized: "the first one blocks App Review", comment: "kind:section-summary · Next up, after “8 things for Alba · ”")
        return "\(things) · \(first)"
    }

    /// "Next up for Alba, 8 things, the first blocks App Review".
    var accessibilityText: String {
        let base = count == 1
            ? String(localized: "Next up for \(appName), 1 thing", comment: "kind:accessibility-label · Next up card")
            : String(localized: "Next up for \(appName), \(count) things", comment: "kind:accessibility-label · Next up card")
        guard entries.first?.impact == .blocksAppReview else { return base }
        return base + ", " + String(localized: "the first blocks App Review", comment: "kind:accessibility-label · Next up card")
    }

    /// The footer under the list: the rule of its order.
    static var footer: String {
        String(localized: "Ordered by impact: App Review, revenue, reach, polish.", comment: "kind:hint · Next up footer")
    }

    /// The footer on Free: "On Free, Next up follows Alba. Pro follows all 5 apps."
    static func freeFooter(appName: String, appCount: Int) -> String {
        String(localized: "On Free, Next up follows \(appName). Pro follows all \(appCount) apps.", comment: "kind:hint · Next up footer on Free")
    }

    /// The first `limit` items, for the menu bar.
    func prefix(_ limit: Int) -> [NextUpEntry] {
        Array(entries.prefix(limit))
    }
}
