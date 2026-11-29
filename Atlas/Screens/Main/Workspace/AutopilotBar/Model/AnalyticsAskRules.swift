//
//  AnalyticsAskRules.swift
//  Atlas
//

import Foundation

/// What every ask that reads the numbers (what to try, a change, prices)
/// tells Claude Code on top of its own steps: read what was pushed and
/// what it did before proposing, leave alone what's still measured, order
/// by impact, and the traps a small app's numbers set.
enum AnalyticsAskRules {
    /// The reads to make before proposing anything.
    static var reads: String {
        String(
            localized: """
            Before proposing, read get_overview (what blocks App Review comes first), get_push_history (what was pushed and \
            when) and get_analytics_changes (what each pushed change did), and get_price_history before any price.
            """,
            comment: "kind:other · assistant prompt: what Analytics asks read first"
        )
    }

    /// The rules for what to propose and how to read the numbers.
    static var rules: String {
        String(
            localized: """
            Skip what's still being measured: a change whose result is measuring or tooFewToTell gets no new proposal on \
            the same text, price or step. Order proposals by impact: what blocks App Review, then revenue, then reach, \
            then polish. When a count is 0, give its bound, not 0% (0 trials from 24 downloads: fewer than 1 in 10). \
            Before naming a cause, check for other changes in the same days (get_push_history, get_app_versions), the \
            newest 3 days (Apple's reports still fill them in), downloads straight from search results that skip the \
            page, and outliers or the developer's own traffic (one country with a page-view rate many times the rest, \
            or where the app's only ratings come from): leave those out and say so. Name each rate's source: a rate \
            called search comes from the Search row of get_analytics_breakdown by source, never from the totals.
            """,
            comment: "kind:other · assistant prompt: how Analytics asks read the numbers"
        )
    }

    /// Both, as one paragraph.
    static var text: String { "\(reads) \(rules)" }
}
