//
//  FindingsNextUpSource.swift
//  Atlas
//

import Foundation

/// Analytics' open findings (board 97), each where its fix is: prices,
/// trials and retention under Revenue, the page and screenshots under
/// Reach, the rest under Polish. At most `limit`, the newest.
struct FindingsNextUpSource: NextUpSource {
    var findings: [AnalyticsFinding]
    static let limit = 3

    func entries(in _: NextUpContext) -> [NextUpEntry] {
        findings.sorted { $0.date > $1.date }.prefix(Self.limit).map { finding in
            let isAssistant = if case .assistant = finding.source { true } else { false }
            let title = finding.action == .appCode ? String(localized: "Open Analytics") : finding.action.title
            return NextUpEntry(
                id: "finding.\(finding.id)",
                impact: Self.impact(of: finding.area),
                date: finding.date,
                tone: isAssistant ? .ai : .neutral,
                systemImage: "chart.line.uptrend.xyaxis",
                title: finding.title,
                why: finding.why,
                pills: isAssistant ? [NextUpEntry.Pill(text: String(localized: "Suggested", comment: "kind:pill · Next up"), style: .machineTranslated)] : [],
                source: finding.source.title,
                howSure: finding.sureness,
                action: NextUpAction(title: title, style: .secondary, effect: .finding(finding.action, title: finding.title)),
                menuDetail: String(localized: "From Analytics · \(title)", comment: "kind:description · menu bar, Next up line")
            )
        }
    }

    static func impact(of area: AnalyticsArea) -> NextUpImpact {
        switch area {
        case .pricing, .retention, .billing, .inAppTexts: .revenue
        case .storePage, .screenshots, .productPages: .reach
        default: .polish
        }
    }
}
