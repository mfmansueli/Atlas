//
//  NextUpEntry.swift
//  Atlas
//

import Foundation

/// One item of Next up (README-DS §18.3, board 97): written the way Atlas
/// writes a card — title (at most 8 words, result first), why (at most 110
/// characters, one number) — with its state pill, who brought it and how
/// sure, a repeated decision's examples, and one action. A source makes
/// it (`NextUpSource`); `NextUpBuilder` ranks it.
struct NextUpEntry: Identifiable, Hashable, Sendable {
    /// Stable across reads: "blocker.ageRating", "suggestions.store.subtitle".
    var id: String
    var impact: NextUpImpact
    /// When it appeared: the newest comes first inside its impact.
    var date: Date
    var tone: NextUpLeadTone
    var systemImage: String
    var title: String
    var why: String?
    var pills: [Pill] = []
    /// Who brought it: "Built-in", "Claude Code"; nil for what the person
    /// or Apple's status says.
    var source: String?
    var howSure: HowSure?
    /// A repeated decision's first examples, "German, French, Italian and
    /// 11 more", and every one for Show All.
    var examples: Examples?
    var action: NextUpAction
    /// The menu bar's second line: "4 answers · Answer…".
    var menuDetail: String

    struct Pill: Hashable, Sendable {
        var text: String
        var style: PillStyle
    }

    struct Examples: Hashable, Sendable {
        var summary: String
        var all: [String]
    }

    /// "1.2.2 can’t be submitted, 4 answers. Blocks App Review. Answer…"
    var accessibilityText: String {
        let head = ([title] + pills.map(\.text)).joined(separator: ", ")
        return "\(head). \(impact.title). \(action.title)"
    }
}
