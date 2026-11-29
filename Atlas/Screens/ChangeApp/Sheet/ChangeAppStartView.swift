//
//  ChangeAppStartView.swift
//  Atlas
//

import SwiftUI

/// Change the App… before it starts (board 100 · Start): what changes and
/// why, the project, the new branch and what to expect, then Cancel ·
/// Start on a Branch. Level 1: nothing goes to Apple.
struct ChangeAppStartView: View {
    let request: ChangeAppRequest
    let project: ChangeAppProject?
    let folder: String
    let branch: String
    let baseBranch: String?
    let actions: ChangeAppSheetActions

    var body: some View {
        ChangeAppSheetFrame(
            title: request.sheetTitle,
            subtitle: String(
                localized: "Claude Code changes \(request.appName)’s code on a new branch. Nothing is sent to Apple.",
                comment: "kind:sheet-text · Change the App…"
            )
        ) {
            ChangeAppKeyValueBox(rows: rows)
            Text(String(localized: "You review the change and upload the build from Xcode yourself.", comment: "kind:safety-line · Change the App…"))
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
        } leading: {
            EmptyView()
        } trailing: {
            Button(String(localized: "Cancel", comment: "kind:button · Secondary")) { actions.close() }
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
            Button(String(localized: "Start on a Branch", comment: "kind:button · Primary")) { actions.start() }
                .primaryButton(isDefault: true)
                .accessibilityIdentifier("changeApp.start")
        }
    }

    private var rows: [ChangeAppKeyValue] {
        var rows = [ChangeAppKeyValue(key: String(localized: "Why", comment: "kind:label · Change the App…"), value: request.why)]
        rows.append(ChangeAppKeyValue(key: String(localized: "Change", comment: "kind:label · Change the App…"), value: request.change ?? request.title))
        rows.append(ChangeAppKeyValue(
            key: String(localized: "Project", comment: "kind:label · Change the App…"),
            value: project?.displayPath ?? ProjectFolderPath.abbreviated(folder), isMonospaced: true
        ))
        let branchValue = baseBranch.map {
            String(localized: "\(branch) (new, from \($0))", comment: "kind:label · Change the App…'s new branch and where it starts")
        } ?? String(localized: "\(branch) (new)", comment: "kind:label · Change the App…'s new branch")
        rows.append(ChangeAppKeyValue(key: String(localized: "Branch", comment: "kind:label · Change the App…"), value: branchValue, isMonospaced: true))
        if let expected = request.expected {
            let value = request.confidence.map { "\(expected) · \($0.word)" } ?? expected
            rows.append(ChangeAppKeyValue(key: String(localized: "Expected", comment: "kind:label · Change the App…"), value: value))
        }
        return rows
    }
}
