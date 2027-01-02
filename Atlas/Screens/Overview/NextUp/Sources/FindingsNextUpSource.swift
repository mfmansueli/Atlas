//
//  FindingsNextUpSource.swift
//  Atlas
//

import Foundation

/// Analytics' open findings, each with the place that fixes it: prices,
/// trials and retention first, with what stops or breaks the app, then the
/// page and screenshots, then the rest. At most `limit`: what stops or breaks the app, then the ones that
/// could bring most downloads, then the newest.
struct FindingsNextUpSource: NextUpSource {
    var findings: [AnalyticsFinding]
    /// Findings whose change to the app is already on a branch: that has
    /// its own row.
    var changing: Set<AnalyticsFinding.ID> = []
    static let limit = 3

    func entries(in _: NextUpContext) -> [NextUpEntry] {
        findings.filter { !changing.contains($0.id) }.sorted { Self.rank($0) > Self.rank($1) }.prefix(Self.limit).map { finding in
            let assistant: String? = if case let .assistant(name) = finding.source { name } else { nil }
            let line = Self.line(finding)
            return NextUpEntry(
                impact: finding.isBreaking ? .revenue : Self.impact(of: finding.area),
                date: finding.date,
                row: OverviewRowContent(
                    id: "finding.\(finding.id)", tone: assistant == nil ? .neutral : .ai, lead: .symbol(Self.systemImage(finding.area)),
                    title: finding.title, line: line, detail: detail(finding, assistant: assistant)
                ),
                menuDetail: line
            )
        }
    }

    private static func rank(_ finding: AnalyticsFinding) -> (Int, Double, Date) {
        (finding.isBreaking ? 1 : 0, finding.gain ?? 0, finding.date)
    }

    /// The finding's own number: "0 of 24 started a trial".
    private static func line(_ finding: AnalyticsFinding) -> String {
        guard let number = finding.numbers.first else {
            return String(localized: "Found in Analytics", comment: "kind:description · an Overview row, a finding without a number")
        }
        return "\(number.label): \(number.value)"
    }

    private func detail(_ finding: AnalyticsFinding, assistant: String?) -> OverviewRowContent.Detail {
        let source = OverviewRowSource(assistant: assistant, howSure: finding.sureness)
        guard finding.action == .appCode else {
            return OverviewRowContent.Detail(
                why: finding.why, source: source, actionTitle: finding.action.title,
                action: .effect(.finding(finding.action, title: finding.title)), canPutOff: true
            )
        }
        return OverviewRowContent.Detail(
            why: finding.why, next: Self.changeAppNext, source: source, actionTitle: finding.action.title,
            action: .effect(.changeApp(finding: finding.id)), startsAssistant: true, canPutOff: true
        )
    }

    /// What Change the App… does, said before it's clicked.
    static var changeAppNext: String {
        SampleStage.isOpen ? SampleText.changeAppNext : String(
            localized: "Claude Code changes a separate copy of the app’s code. You check it and upload the build.",
            comment: "kind:description · an open Overview row, a change to the app"
        )
    }

    private static func systemImage(_ area: AnalyticsArea) -> String {
        switch area {
        case .pricing, .retention, .billing: "tag"
        case .screenshots: "photo.on.rectangle"
        case .storePage, .inAppTexts, .productPages: "textformat"
        case .app: "sparkles"
        default: "chart.line.uptrend.xyaxis"
        }
    }

    static func impact(of area: AnalyticsArea) -> NextUpImpact {
        switch area {
        // What changes in the app itself is how it shows what it sells.
        case .pricing, .retention, .billing, .inAppTexts, .app: .revenue
        case .storePage, .screenshots, .productPages: .reach
        default: .polish
        }
    }
}
