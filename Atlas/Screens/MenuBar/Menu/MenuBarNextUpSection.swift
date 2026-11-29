//
//  MenuBarNextUpSection.swift
//  Atlas
//

import SwiftUI

/// “Next up · 10 things” in the menu bar's menu (board 97): per app its
/// first three items, each opening Atlas at that place, “Nothing needs
/// you” for an app with none, and on Free the apps only Pro follows.
struct MenuBarNextUpSection: View {
    let snapshot: MenuBarSnapshot
    let actions: MenuBarActions

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            header(MenuBarNextUpApp.header(count: snapshot.nextUpCount))
            ForEach(snapshot.nextUp) { app in
                if snapshot.nextUp.count > 1 || snapshot.nextUpProLine != nil {
                    appName(app.appName)
                }
                if app.entries.isEmpty {
                    MenuBarItemButton(
                        title: String(localized: "Nothing needs you", comment: "kind:empty-title · Next up"), systemImage: "checkmark.circle",
                        identifier: "menuBar.nextUp.\(app.appID).empty"
                    ) {
                        actions.open(.section(.overview, appID: app.appID))
                    }
                }
                ForEach(app.entries) { entry in
                    MenuBarItemButton(
                        title: entry.title, systemImage: entry.systemImage, detail: entry.menuDetail,
                        identifier: "menuBar.nextUp.\(app.appID).\(entry.id)"
                    ) {
                        actions.open(entry.action.effect.destination(appID: app.appID))
                    }
                }
            }
            if let line = snapshot.nextUpProLine {
                Text(line)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .padding(.horizontal, Spacing.small)
                    .padding(.vertical, Spacing.xxSmall)
                    .accessibilityIdentifier("menuBar.nextUp.pro")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("menuBar.nextUp")
    }

    private func header(_ title: String) -> some View {
        Text(title)
            .atlasTextStyle(.subheadline)
            .fontWeight(.semibold)
            .foregroundStyle(Palette.label2)
            .padding(.horizontal, Spacing.small)
            .padding(.top, Spacing.small)
            .padding(.bottom, Spacing.xxSmall)
            .accessibilityAddTraits(.isHeader)
    }

    private func appName(_ name: String) -> some View {
        Text(name)
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label3)
            .padding(.horizontal, Spacing.small)
            .padding(.top, Spacing.xxSmall)
    }
}
