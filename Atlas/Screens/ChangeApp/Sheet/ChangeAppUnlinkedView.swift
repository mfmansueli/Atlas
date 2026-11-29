//
//  ChangeAppUnlinkedView.swift
//  Atlas
//

import SwiftUI

/// Change the App… before the app has a project (board 100 · No project):
/// the project Atlas found and whether it builds the app's bundle ID, then
/// Choose Another Folder… · Cancel · Use This Project. With nothing found,
/// the sheet's button chooses the folder.
struct ChangeAppUnlinkedView: View {
    let request: ChangeAppRequest
    /// The folder Atlas found, read.
    let found: ChangeAppProject?
    let actions: ChangeAppSheetActions

    var body: some View {
        ChangeAppSheetFrame(
            title: String(localized: "Link \(request.appName)’s Xcode Project", comment: "kind:sheet-title · Change the App…"),
            subtitle: subtitle
        ) {
            ChangeAppKeyValueBox(rows: rows)
            Text(String(localized: "Atlas reads and changes files only in that folder, on a branch.", comment: "kind:safety-line · Change the App…"))
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
        } leading: {
            if found != nil {
                Button(String(localized: "Choose Another Folder…", comment: "kind:button · Plain")) { actions.chooseFolder() }
                    .plainButton()
                    .accessibilityIdentifier("changeApp.chooseFolder")
            }
        } trailing: {
            Button(String(localized: "Cancel", comment: "kind:button · Secondary")) { actions.close() }
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
            if found != nil {
                Button(String(localized: "Use This Project", comment: "kind:button · Primary")) { actions.useProject() }
                    .primaryButton(isDefault: true)
                    .accessibilityIdentifier("changeApp.useProject")
            } else {
                Button(String(localized: "Choose Folder…", comment: "kind:button · Primary")) { actions.chooseFolder() }
                    .primaryButton(isDefault: true)
                    .accessibilityIdentifier("changeApp.chooseFolder")
            }
        }
    }

    private var subtitle: String {
        if let name = found?.projectName {
            return String(
                localized: "Claude Code needs the folder with \(name) to change the code.", comment: "kind:sheet-text · Change the App…, project found"
            )
        }
        return String(
            localized: "Claude Code needs the folder with \(request.appName)’s Xcode project to change the code.",
            comment: "kind:sheet-text · Change the App…, no project found"
        )
    }

    private var rows: [ChangeAppKeyValue] {
        let foundKey = String(localized: "Found", comment: "kind:label · Change the App…")
        guard let found else {
            return [ChangeAppKeyValue(key: foundKey, value: String(localized: "No project found yet", comment: "kind:empty-state · Change the App…"))]
        }
        let path = found.projectName.map { "\(ProjectFolderPath.abbreviated(found.folder))/\($0)" } ?? ProjectFolderPath.abbreviated(found.folder)
        let match = found.matchesBundleID
            ? String(localized: "\(request.bundleID) · matches \(request.appName)", comment: "kind:label · the project builds the app")
            : String(localized: "\(request.bundleID) · not found in this project", comment: "kind:label · the project doesn't name the app's bundle ID")
        return [
            ChangeAppKeyValue(key: foundKey, value: path, isMonospaced: true),
            ChangeAppKeyValue(key: String(localized: "Bundle ID", comment: "kind:label · Change the App…"), value: match),
        ]
    }
}
