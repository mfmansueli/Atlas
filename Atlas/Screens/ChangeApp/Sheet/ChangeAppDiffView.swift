//
//  ChangeAppDiffView.swift
//  Atlas
//

import SwiftUI

/// Change the App… once the change is on its branch (board 100 · Diff):
/// the files with their lines added and removed, what was checked (built,
/// tests, the commit not merged), and the next step, yours: upload a build
/// in Xcode. Once the build arrived, the next step says so.
struct ChangeAppDiffView: View {
    let link: ChangeAppLink
    let actions: ChangeAppSheetActions

    private var report: ChangeAppReport? { link.report }

    var body: some View {
        ChangeAppSheetFrame(title: title, subtitle: subtitle) {
            if let report, !report.files.isEmpty {
                DiffSummary(files: report.diffFiles)
                    .accessibilityLabel(Text(String(localized: "Changed files", comment: "kind:accessibility-label · Change the App…")))
            }
            if !checks.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    ForEach(checks, id: \.self) { check in
                        Label {
                            Text(check)
                        } icon: {
                            Image(systemName: "checkmark.circle").foregroundStyle(Palette.ok)
                        }
                        .atlasTextStyle(.callout)
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("changeApp.checks")
            }
            nextStep
        } leading: {
            Button(String(localized: "Show Diff", comment: "kind:button · Plain")) { actions.showOutput() }
                .plainButton()
                .accessibilityIdentifier("changeApp.showDiff")
        } trailing: {
            Button(String(localized: "Close", comment: "kind:button · Secondary")) { actions.close() }
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("changeApp.close")
            Button(String(localized: "Open in Xcode", comment: "kind:button · Primary")) { actions.openInXcode() }
                .primaryButton(isDefault: true)
                .accessibilityIdentifier("changeApp.openInXcode")
        }
    }

    /// “3 Files Changed on atlas/free-week”.
    private var title: String {
        let count = report?.files.count ?? 0
        return count == 1
            ? String(localized: "1 File Changed on \(link.branch)", comment: "kind:sheet-title · Change the App…'s diff")
            : String(localized: "\(count) Files Changed on \(link.branch)", comment: "kind:sheet-title · Change the App…'s diff")
    }

    private var subtitle: String {
        report?.summary ?? String(localized: "The change is on its branch; nothing in \(link.baseName) changed.", comment: "kind:sheet-text · Change the App…'s diff")
    }

    /// Built, tests passed, the commit not merged.
    private var checks: [String] {
        var checks: [String] = []
        if report?.built == true { checks.append(String(localized: "The app builds", comment: "kind:status · Change the App…'s checks")) }
        if let passed = report?.testsPassed, passed > 0 {
            checks.append(String(localized: "\(passed) tests passed", comment: "kind:status · Change the App…'s checks"))
        }
        if let commit = report?.commit {
            checks.append(String(localized: "Commit \(commit) · not merged into \(link.baseName)", comment: "kind:status · Change the App…'s checks"))
        }
        return checks
    }

    @ViewBuilder
    private var nextStep: some View {
        if link.phase == .buildReady, let title = link.followTitle {
            NextStep(title: title, text: link.submitTitle, systemImage: "checkmark.circle")
        } else {
            NextStep(
                title: String(localized: "Next: upload a build in Xcode", comment: "kind:next-step-title · Change the App…"),
                text: String(
                    localized: "Product → Archive, then Distribute App. Atlas watches App Store Connect and tells you when it arrives.",
                    comment: "kind:next-step-text · Change the App…"
                ),
                systemImage: "arrow.up.forward.app"
            )
        }
    }
}
