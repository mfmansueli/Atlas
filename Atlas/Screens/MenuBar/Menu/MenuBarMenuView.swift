//
//  MenuBarMenuView.swift
//  Atlas
//

import SwiftUI

/// The menu under the menu bar icon (boards 46 and 103): what's running
/// now, each with a bar and about how long is left, or "Everything is up to
/// date" with the last and next check; what needs the person and each app's
/// Next up, every line opening Atlas at that place; then Open Atlas, Review
/// & Push…, Check Now, Pause Background Work, Pause Auto-Reply (while it's
/// on), Settings… and Quit Atlas. It's never taller than `maxHeight`: the
/// status and the commands stay, and the list between them scrolls.
struct MenuBarMenuView: View {
    let snapshot: MenuBarSnapshot
    let actions: MenuBarActions
    /// The room under the icon on its screen.
    var maxHeight: CGFloat = .infinity

    var body: some View {
        let showsList = snapshot.showsNextUp || !snapshot.shownNeeds.isEmpty
        MenuBarMenuLayout(maxHeight: maxHeight - 2 * Spacing.xSmall) {
            VStack(alignment: .leading, spacing: Metrics.menuBarRowSpacing) {
                status
                separator
            }
            if showsList {
                MenuBarScrollList { list(scroll: $0) }
            }
            VStack(alignment: .leading, spacing: Metrics.menuBarRowSpacing) {
                if showsList { separator }
                commands
            }
        }
        .padding(Spacing.xSmall)
        .frame(width: Metrics.menuBarWidth)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Atlas"))
        .accessibilityIdentifier("menuBar.menu")
    }

    /// What waits: the lines only "Needs you" has, then Next up.
    @ViewBuilder
    private func list(scroll: ScrollViewProxy) -> some View {
        let needs = snapshot.shownNeeds
        if !needs.isEmpty {
            MenuBarSectionHeader(title: String(localized: "Needs you"))
            ForEach(needs) { need in
                MenuBarItemButton(title: need.title, systemImage: need.systemImage, detail: need.detail, identifier: "menuBar.need.\(need.id)") {
                    actions.open(need.destination)
                }
            }
        }
        if snapshot.showsNextUp {
            if !needs.isEmpty { separator }
            MenuBarNextUpSection(snapshot: snapshot, actions: actions, scroll: scroll)
        }
    }

    @ViewBuilder
    private var commands: some View {
        MenuBarItemButton(
            title: String(localized: "Open Atlas"), systemImage: "arrow.up.forward.app", shortcut: "⌘O",
            identifier: "menuBar.openAtlas", action: actions.openAtlas
        )
        .keyboardShortcut("o", modifiers: .command)
        MenuBarItemButton(
            title: String(localized: "Review & Push…"), systemImage: "arrow.up.circle",
            count: snapshot.reviewPushCount, identifier: "menuBar.reviewPush"
        ) {
            actions.open(.reviewPush)
        }
        MenuBarItemButton(
            title: String(localized: "Check Now"), systemImage: "arrow.clockwise", shortcut: "⌘R",
            identifier: "menuBar.checkNow", action: actions.checkNow
        )
        .keyboardShortcut("r", modifiers: .command)
        MenuBarItemButton(
            title: snapshot.isPaused ? String(localized: "Resume Background Work") : String(localized: "Pause Background Work"),
            systemImage: snapshot.isPaused ? "play.circle" : "pause.circle",
            identifier: "menuBar.pause"
        ) {
            actions.setPaused(!snapshot.isPaused)
        }
        if let autoReplyPaused = snapshot.autoReplyPaused {
            MenuBarItemButton(
                title: autoReplyPaused ? String(localized: "Resume Auto-Reply") : String(localized: "Pause Auto-Reply"),
                systemImage: autoReplyPaused ? "play.circle" : "pause.circle",
                identifier: "menuBar.autoReplyPause"
            ) {
                actions.setAutoReplyPaused(!autoReplyPaused)
            }
        }
        separator
        MenuBarItemButton(
            title: String(localized: "Settings…"), systemImage: "gearshape", shortcut: "⌘,",
            identifier: "menuBar.settings", action: actions.openSettings
        )
        .keyboardShortcut(",", modifiers: .command)
        MenuBarItemButton(title: String(localized: "Quit Atlas"), systemImage: "power", shortcut: "⌘Q", identifier: "menuBar.quit", action: actions.quit)
            .keyboardShortcut("q", modifiers: .command)
    }

    /// "Running now" and its jobs, or one line saying nothing runs.
    @ViewBuilder
    private var status: some View {
        if snapshot.jobs.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(snapshot.quietTitle)
                    .atlasTextStyle(.headline)
                    .foregroundStyle(snapshot.connectionProblem == nil ? Palette.label : Palette.err)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("menuBar.quietTitle")
                Text(snapshot.checkLine)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .monospacedDigit()
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("menuBar.checkLine")
            }
            .padding(.horizontal, Metrics.menuBarRowInset)
            .padding(.vertical, Spacing.small)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            MenuBarSectionHeader(title: String(localized: "Running now"))
            ForEach(snapshot.jobs) { MenuBarJobRow(job: $0) }
        }
    }

    private var separator: some View {
        Rectangle()
            .fill(Palette.separator)
            .frame(height: 1)
            .padding(.horizontal, Metrics.menuBarRowInset)
            .padding(.vertical, Spacing.xxSmall)
            .accessibilityHidden(true)
    }
}

#Preview {
    MenuBarMenuView(
        snapshot: MenuBarSnapshot(
            jobs: [BackgroundJob(
                id: "push", kind: .push, title: "Pushing to App Store Connect", fraction: 0.61,
                detail: "14 of 23 changes · Lumen Journal · about 1 min left"
            )],
            needs: [BackgroundNeed(
                id: "reviews", title: "6 reviews need a reply", detail: "Replies are suggested in each language",
                destination: .reviewPush, systemImage: "star.bubble"
            )],
            checkLine: "Last checked today at 18:20 · next check at 19:20",
            reviewPushCount: 4
        ),
        actions: MenuBarActions()
    )
}
