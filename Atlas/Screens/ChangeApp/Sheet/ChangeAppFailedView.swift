//
//  ChangeAppFailedView.swift
//  Atlas
//

import SwiftUI

/// Change the App… when the run failed (board 100 · Failed): an amber
/// banner inside the sheet, never purple, with where and why; the branch
/// and how far the steps came; then Show Log · Close · Try Again (AI),
/// which goes on with the same branch and the error.
struct ChangeAppFailedView: View {
    let link: ChangeAppLink
    /// How far the run came, when it reported nothing.
    let reached: ChangeAppProgress.Step
    let actions: ChangeAppSheetActions

    var body: some View {
        ChangeAppSheetFrame(title: title, subtitle: subtitle) {
            Banner(kind: .warning, title: bannerTitle, message: bannerMessage) {
                EmptyView()
            }
            .aiFailureArrival(key: link.finishedAt.map { "\(link.id).\($0.timeIntervalSince1970)" })
            .accessibilityIdentifier("changeApp.failure")
            ChangeAppKeyValueBox(rows: rows)
        } leading: {
            if link.runID != nil {
                Button(String(localized: "Show Log", comment: "kind:button · Plain")) { actions.showOutput() }
                    .plainButton()
            }
        } trailing: {
            Button(String(localized: "Close", comment: "kind:button · Secondary")) { actions.close() }
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("changeApp.close")
            Button { actions.retry() } label: {
                AIStartLabel(String(localized: "Try Again", comment: "kind:button · AI, secondary"))
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("changeApp.retry")
        }
    }

    private var buildFailed: Bool {
        link.report?.built == false
    }

    private var title: String {
        if buildFailed { return String(localized: "The Build Failed After the Change", comment: "kind:sheet-title · Change the App… failed") }
        if (link.report?.testsFailed ?? 0) > 0 {
            return String(localized: "The Tests Failed After the Change", comment: "kind:sheet-title · Change the App… failed")
        }
        return String(localized: "The Change Stopped Before It Was Done", comment: "kind:sheet-title · Change the App… failed")
    }

    private var subtitle: String {
        String(localized: "The branch is kept; nothing in \(link.baseName) changed.", comment: "kind:sheet-text · Change the App… failed")
    }

    /// “OnboardingView.swift, line 88”, or the run's problem.
    private var bannerTitle: String {
        link.report?.problemPlace ?? link.runProblem ?? String(localized: "Claude Code stopped", comment: "kind:error · Change the App… failed")
    }

    private var bannerMessage: String? {
        if let message = link.report?.problem?.message {
            return String(
                localized: "\(message) Claude Code can try again with this error.", comment: "kind:error · Change the App… failed; the problem first"
            )
        }
        if link.report?.problemPlace == nil, link.runProblem != nil { return link.runProblemDetail }
        return link.report?.summary
    }

    private var rows: [ChangeAppKeyValue] {
        let commits = link.report?.commits ?? 0
        let branch = commits == 1
            ? String(localized: "\(link.branch) · 1 commit", comment: "kind:label · a branch and its commits")
            : String(localized: "\(link.branch) · \(commits) commits", comment: "kind:label · a branch and its commits")
        return [
            ChangeAppKeyValue(key: String(localized: "Branch", comment: "kind:label · Change the App…"), value: branch, isMonospaced: true),
            ChangeAppKeyValue(
                key: String(localized: "Steps", comment: "kind:label · Change the App…"),
                value: ChangeAppSheetState.stepsLine(report: link.report, reached: reached)
            ),
        ]
    }
}
