//
//  ResultsNextUpSource.swift
//  Atlas
//

import Foundation

/// A change that made things worse, with the way back: "Go back to the old
/// screenshots". The rest of what changed is in Analytics → After Changes.
struct ResultsNextUpSource: NextUpSource {
    var results: [ResultEntry]

    func entries(in context: NextUpContext) -> [NextUpEntry] {
        results.filter { $0.needsDecision && $0.canRestore }.map { entry in
            let line = entry.result.flatMap { Self.line(entry, result: $0) } ?? entry.title
            return NextUpEntry(
                impact: .reach,
                date: entry.change.date,
                row: OverviewRowContent(
                    id: "result.\(entry.id)", tone: .neutral, lead: .symbol("photo.on.rectangle"),
                    title: Self.title(entry.change.kind), line: line,
                    detail: OverviewRowContent.Detail(
                        why: entry.result.map { Self.why(entry, result: $0, appName: context.appName) } ?? entry.why,
                        next: Self.next(entry), source: OverviewRowSource(howSure: entry.howSure ?? .notVerySure),
                        actionTitle: String(localized: "Restore…", comment: "kind:button · an open Overview row, brings the earlier version back"),
                        action: .restore(entry.id), canPutOff: true
                    )
                ),
                menuDetail: line
            )
        }
    }

    static func title(_ kind: ChangeKind) -> String {
        switch kind {
        case .searchText: String(localized: "Go back to the old search text", comment: "kind:title · an Overview row, a change that did worse")
        case .pageText: String(localized: "Go back to the old page text", comment: "kind:title · an Overview row, a change that did worse")
        case .screenshots: String(localized: "Go back to the old screenshots", comment: "kind:title · an Overview row, a change that did worse")
        case .prices: String(localized: "Go back to the old prices", comment: "kind:title · an Overview row, a change that did worse")
        case .inAppTexts: String(localized: "Go back to the old paywall text", comment: "kind:title · an Overview row, a change that did worse")
        }
    }

    /// "Half as many people open the page now".
    private static func line(_ entry: ResultEntry, result: ChangeResult) -> String? {
        guard let ratio = result.main.ratio else { return nil }
        let isHalf = (0.4...0.6).contains(ratio)
        switch entry.change.stage {
        case .impressions:
            return isHalf
                ? String(localized: "Search shows it half as often now", comment: "kind:description · an Overview row, a change that did worse")
                : String(localized: "Search shows it less often now", comment: "kind:description · an Overview row, a change that did worse")
        case .pageViews:
            return isHalf
                ? String(localized: "Half as many people open the page now", comment: "kind:description · an Overview row, a change that did worse")
                : String(localized: "Fewer people open the page now", comment: "kind:description · an Overview row, a change that did worse")
        case .downloads:
            return isHalf
                ? String(localized: "Half as many people download it now", comment: "kind:description · an Overview row, a change that did worse")
                : String(localized: "Fewer people download it now", comment: "kind:description · an Overview row, a change that did worse")
        case .trials:
            return isHalf
                ? String(localized: "Half as many people start a free trial now", comment: "kind:description · an Overview row, a change that did worse")
                : String(localized: "Fewer people start a free trial now", comment: "kind:description · an Overview row, a change that did worse")
        default:
            return nil
        }
    }

    /// "14%" and "7%", with a decimal only when they'd read the same.
    private static func rates(_ result: ChangeResult) -> (before: String, after: String) {
        guard let before = result.main.before.fraction, let after = result.main.after.fraction else {
            return (result.main.before.text, result.main.after.text)
        }
        let whole = (before: AnalyticsText.wholePercent(before), after: AnalyticsText.wholePercent(after))
        return whole.before == whole.after ? (AnalyticsText.percent(before), AnalyticsText.percent(after)) : whole
    }

    /// "Before Nov 17, 14% of people who saw Alba in search opened its
    /// page. Now 7% do."
    private static func why(_ entry: ResultEntry, result: ChangeResult, appName: String) -> String {
        let day = ResultReading.dayText(entry.change.date)
        let (before, after) = rates(result)
        switch entry.change.stage {
        case .impressions:
            guard let reach = result.main.reach else { return entry.why }
            return String(
                localized: "Before \(day), search showed \(appName) \(reach.before.text) times a week. Now it’s \(reach.after.text).",
                comment: "kind:why · an open Overview row, a change that did worse"
            )
        case .pageViews where entry.change.kind == .searchText || entry.change.kind == .screenshots:
            return String(
                localized: "Before \(day), \(before) of people who saw \(appName) in search opened its page. Now \(after) do.",
                comment: "kind:why · an open Overview row, a change that did worse"
            )
        case .downloads:
            return String(
                localized: "Before \(day), \(before) of people who opened the page downloaded \(appName). Now \(after) do.",
                comment: "kind:why · an open Overview row, a change that did worse"
            )
        case .trials:
            return String(
                localized: "Before \(day), \(before) of people who downloaded \(appName) started a free trial. Now \(after) do.",
                comment: "kind:why · an open Overview row, a change that did worse"
            )
        default:
            return entry.why
        }
    }

    private static func next(_ entry: ResultEntry) -> String {
        let goes = String(localized: "The old set goes to Review & Push. Nothing is sent yet.", comment: "kind:description · an open Overview row, Restore…")
        guard entry.otherChanges > 0 else { return goes }
        return goes + " " + String(
            localized: "Other things changed in the same days, so it may not be this one.",
            comment: "kind:description · an open Overview row, a change that did worse"
        )
    }
}
