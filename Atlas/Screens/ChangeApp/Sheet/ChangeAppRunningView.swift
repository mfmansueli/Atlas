//
//  ChangeAppRunningView.swift
//  Atlas
//

import SwiftUI

/// Change the App… while Claude Code works (board 100 · Running): its four
/// countable steps (Read · Change · Build · Test) with “2 of 4” and the
/// bar, one unit at a time (§7 Working). The sheet can close; Atlas says
/// when it's done.
struct ChangeAppRunningView: View {
    let link: ChangeAppLink
    let progress: ChangeAppProgress
    let actions: ChangeAppSheetActions

    var body: some View {
        ChangeAppSheetFrame(
            title: String(localized: "Changing \(link.request.appName) on \(link.branch)", comment: "kind:sheet-title · Change the App… while it runs"),
            subtitle: String(localized: "You can close this; Atlas tells you when it’s done.", comment: "kind:hint · Change the App… while it runs")
        ) {
            LoopRunProgressView(headline: progress.headline, progress: progress.progress, units: progress.units)
                .accessibilityLabel(Text(progress.accessibilityLabel))
                .padding(Spacing.medium)
                .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        } leading: {
            Button(String(localized: "Show Output", comment: "kind:button · Plain")) { actions.showOutput() }
                .plainButton()
        } trailing: {
            Button(String(localized: "Stop", comment: "kind:button · Secondary")) { actions.stop() }
                .secondaryButton()
                .accessibilityIdentifier("changeApp.stop")
            Button(String(localized: "Close", comment: "kind:button · Secondary")) { actions.close() }
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("changeApp.close")
        }
    }
}
