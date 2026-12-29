//
//  MenuBarNextUpSection.swift
//  Atlas
//

import SwiftUI

/// “Next up · 10 things” in the menu bar's menu (boards 97 and 103). With
/// several apps each is a row with its count, the most urgent first, and
/// one is open at a time: the first until the person picks another, which
/// scrolls into view. The open app lists its first three items, each opening
/// Atlas at that place, then Show N More for the rest on its Overview. The
/// apps with nothing share one line, and on Free the apps only Pro follows
/// are named under it.
struct MenuBarNextUpSection: View {
    let snapshot: MenuBarSnapshot
    let actions: MenuBarActions
    let scroll: ScrollViewProxy

    /// What the person opened or closed; nil until they do.
    @State private var choice: Choice?

    var body: some View {
        let apps = MenuBarNextUpApp.byUrgency(snapshot.nextUp)
        let opened = choice.map(\.appID) ?? apps.first?.id
        VStack(alignment: .leading, spacing: Metrics.menuBarRowSpacing) {
            if !apps.isEmpty {
                MenuBarSectionHeader(title: MenuBarNextUpApp.header(count: snapshot.nextUpCount))
            }
            ForEach(apps) { app in
                if groupsApps { row(app, isOpen: app.id == opened).id(app.id) }
                if !groupsApps || app.id == opened { items(of: app) }
            }
            VStack(alignment: .leading, spacing: Metrics.menuBarRowSpacing) {
                idle
                if let line = snapshot.nextUpProLine {
                    Text(line)
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .padding(.horizontal, Metrics.menuBarRowInset)
                        .padding(.vertical, Spacing.xxSmall)
                        .accessibilityIdentifier("menuBar.nextUp.pro")
                }
            }
            .id(Self.endID)
        }
        .onChange(of: choice?.appID) { _, appID in
            guard let appID else { return }
            // Up to the row after its items: only that one can end up under the chevron.
            let next = apps.drop { $0.id != appID }.dropFirst().first?.id
            Task { scroll.scrollTo(next ?? Self.endID) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("menuBar.nextUp")
    }

    /// The lines after the last app.
    private static let endID = "menuBar.nextUp.end"

    /// One app needs no row to say whose the items are.
    private var groupsApps: Bool {
        snapshot.nextUp.count > 1 || snapshot.nextUpProLine != nil
    }

    private func row(_ app: MenuBarNextUpApp, isOpen: Bool) -> some View {
        MenuBarItemButton(
            title: app.appName, systemImage: isOpen ? "chevron.down" : "chevron.forward", count: app.count, countBlocks: app.blocksAppReview,
            identifier: "menuBar.nextUp.\(app.appID)"
        ) {
            choice = Choice(appID: isOpen ? nil : app.id)
        }
        .accessibilityLabel(Text(app.accessibilityText))
        .accessibilityValue(isOpen ? Text("Expanded") : Text("Collapsed"))
    }

    @ViewBuilder
    private func items(of app: MenuBarNextUpApp) -> some View {
        ForEach(app.entries) { entry in
            MenuBarItemButton(
                title: entry.title, systemImage: entry.systemImage, detail: entry.menuDetail, identifier: "menuBar.nextUp.\(app.appID).\(entry.id)"
            ) {
                actions.open(entry.action.effect.destination(appID: app.appID))
            }
        }
        if app.hiddenCount > 0 {
            MenuBarItemButton(
                title: String(localized: "Show \(app.hiddenCount) More", comment: "kind:button"), identifier: "menuBar.nextUp.more.\(app.appID)"
            ) {
                actions.open(.section(.overview, appID: app.appID))
            }
        }
    }

    /// The apps with nothing; one of them opens its Overview, several open
    /// Atlas.
    @ViewBuilder
    private var idle: some View {
        let apps = snapshot.nextUp.filter(\.entries.isEmpty)
        if let line = MenuBarNextUpApp.idleLine(apps.map(\.appName), isEveryApp: apps.count == snapshot.nextUp.count) {
            MenuBarItemButton(title: line, systemImage: "checkmark.circle", identifier: "menuBar.nextUp.empty") {
                if apps.count == 1 {
                    actions.open(.section(.overview, appID: apps[0].appID))
                } else {
                    actions.openAtlas()
                }
            }
        }
    }

    /// The app the person opened; nil when they closed the open one.
    private struct Choice {
        var appID: StoreApp.ID?
    }
}
