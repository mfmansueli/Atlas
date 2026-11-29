//
//  ReviewRiskNextUpSource.swift
//  Atlas
//

import Foundation

/// App Review risks from the last check (board 97), already one per risk
/// however many languages it's in (`ReviewRiskGrouping`): what blocks or
/// is likely rejected goes under Blocks App Review, what's only worth a
/// look under Polish. A Support URL missing in some languages offers
/// Copy English to All.
struct ReviewRiskNextUpSource: NextUpSource {
    var report: ReviewRiskReport

    /// Languages named before “and 11 more”.
    static let exampleCount = 3

    func entries(in context: NextUpContext) -> [NextUpEntry] {
        report.risks.map { risk in
            let locales = Self.locales(of: risk)
            return NextUpEntry(
                id: "risk.\(risk.id)",
                impact: risk.level == .check ? .polish : .blocksAppReview,
                date: report.checkedAt,
                tone: risk.level == .check ? .neutral : .warn,
                systemImage: risk.check == .links ? "link" : "exclamationmark.triangle",
                title: risk.title,
                why: risk.why,
                source: risk.foundBy ?? String(localized: "Built-in"),
                howSure: risk.howSure,
                examples: locales.count > Self.exampleCount ? Self.examples(locales) : nil,
                action: Self.action(for: risk, locales: locales, primary: context.primaryLocale),
                menuDetail: risk.check.name
            )
        }
    }

    /// The languages a risk shows in, in its evidence's order.
    static func locales(of risk: ReviewRisk) -> [String] {
        var seen: Set<String> = []
        return risk.evidence.compactMap(\.locale).filter { seen.insert($0).inserted }
    }

    /// "German, French, Italian and 11 more", and every name.
    static func examples(_ codes: [String]) -> NextUpEntry.Examples {
        let names = codes.map { StoreLocaleCatalog.locale(code: $0)?.name ?? $0 }
        let shown = names.prefix(exampleCount).joined(separator: ", ")
        let summary = names.count > exampleCount
            ? String(localized: "\(shown) and \(names.count - exampleCount) more", comment: "kind:hint · Next up, a repeated decision’s examples")
            : names.formatted(.list(type: .and))
        return NextUpEntry.Examples(summary: summary, all: names)
    }

    private static func action(for risk: ReviewRisk, locales: [String], primary: String?) -> NextUpAction {
        if risk.id == "\(ReviewRiskCheckID.links.rawValue):supportURL.missing", let primary, !locales.isEmpty, !locales.contains(primary) {
            let name = StoreLocaleCatalog.locale(code: primary)?.name ?? primary
            return NextUpAction(
                title: String(localized: "Copy \(name) to All", comment: "kind:button · Next up, copies the primary language’s Support URL"),
                style: .tinted,
                effect: .copyPrimaryField(.supportURL, locales: locales)
            )
        }
        let section = risk.check.section
        var intent = ReviewRiskDestination.intent(for: risk.check)
        if intent == nil, section == .storePage, let first = locales.first { intent = .showLanguage(first) }
        return NextUpAction(title: String(localized: "Show"), style: .secondary, effect: .open(section, intent))
    }
}
