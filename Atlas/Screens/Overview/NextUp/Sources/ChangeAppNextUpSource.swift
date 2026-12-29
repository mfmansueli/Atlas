//
//  ChangeAppNextUpSource.swift
//  Atlas
//

import Foundation

/// A change to the app that Claude Code finished on a branch: it waits for
/// a build from Xcode (Change the App…).
struct ChangeAppNextUpSource: NextUpSource {
    var links: [ChangeAppLink]

    func entries(in _: NextUpContext) -> [NextUpEntry] {
        links.filter { $0.phase == .changed || $0.phase == .waitingForBuild }.map { link in
            let line = String(
                localized: "The code is ready on \(link.branch). Upload it from Xcode", comment: "kind:description · an Overview row, a branch without a build"
            )
            return NextUpEntry(
                impact: .revenue,
                date: link.finishedAt ?? link.startedAt,
                row: OverviewRowContent(
                    id: "change.\(link.id)", tone: .accent, lead: .symbol("clock"),
                    title: String(localized: "Upload a build with the change", comment: "kind:title · an Overview row, after Change the App…"),
                    line: line,
                    detail: OverviewRowContent.Detail(
                        why: link.report?.summary,
                        next: link.phase == .waitingForBuild
                            ? String(localized: "Atlas checks App Store Connect every 5 minutes for it.", comment: "kind:description · an open Overview row")
                            : nil,
                        source: OverviewRowSource(assistant: MCPClientKind.claudeCode.title),
                        actionTitle: String(localized: "Show Changes", comment: "kind:button · a toast"), action: .showChange(link.id)
                    )
                ),
                menuDetail: line
            )
        }
    }
}
