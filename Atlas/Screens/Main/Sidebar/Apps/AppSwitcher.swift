//
//  AppSwitcher.swift
//  Atlas
//

import SwiftUI

/// The top of the sidebar (board 63): the app being viewed and its team
/// beside a round chevron, opening the app menu (also ⌘K). A last line
/// says how many other apps there are and, in purple, which have
/// suggestions waiting. The tour's first tip points at it.
struct AppSwitcher: View {
    @Bindable var viewModel: AppListViewModel
    let accounts: [TeamAccount]
    let currentAccountID: TeamAccount.ID?
    let indicators: (StoreApp) -> AppIndicators
    var onSelectAccount: (TeamAccount) -> Void = { _ in }
    var onAddKey: () -> Void = {}
    /// Opens the menu right away (a DEBUG scene).
    var startsOpen = false
    /// The "5 other apps" line; a sidebar shorter than 600 pt drops it
    /// (board 71).
    var showsOthers = true

    @State private var isPresented = false
    @State private var isHovered = false
    /// Accounts and keys, or Add App, opened from the menu.
    @State private var sheet: MenuSheet?
    @Environment(\.openSettings) private var openSettings
    /// For Add's toast; nil in previews.
    @Environment(WorkspaceNavigator.self) private var navigator: WorkspaceNavigator?
    /// Free's one account, for Add Another Key…'s PRO chip; nil in previews.
    @Environment(ProGate.self) private var pro: ProGate?
    @Environment(\.isSampleApp) private var isSampleApp
    /// The Sample App's menu; nil in previews.
    @Environment(SampleSession.self) private var sample: SampleSession?
    @Environment(AppSession.self) private var session: AppSession?

    /// The sheets the app menu opens.
    private enum MenuSheet: String, Identifiable {
        case accounts
        case addApp

        var id: String { rawValue }
    }

    /// Closes the menu (or the other sheet), then opens `next` once it's
    /// gone: a sheet asked for while the popover closes doesn't show.
    private func openSheet(_ next: MenuSheet) {
        isPresented = false
        sheet = nil
        Task {
            try? await Task.sleep(for: .milliseconds(250))
            sheet = next
        }
    }

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            label
        }
        .buttonStyle(.plain)
        .keyboardShortcut("k", modifiers: .command)
        .help(isSampleApp ? SampleText.cardTooltip : String(localized: "Switch app  ⌘K"))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(spokenLabel))
        .accessibilityValue(Text(isSampleApp ? "" : teamLine))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("sidebar.appSwitcher")
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            if isSampleApp { sampleMenu } else { menu }
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .accounts:
                AccountsSheet(
                    accounts: accounts, currentAccountID: currentAccountID, currentAppCount: viewModel.hasLoaded ? viewModel.apps.count : nil,
                    onSwitch: onSelectAccount,
                    // The window's Add Another Key sheet, once this one is gone.
                    onAddKey: {
                        Task {
                            try? await Task.sleep(for: .milliseconds(250))
                            onAddKey()
                        }
                    },
                    onManageKeys: {
                        SettingsNavigation.shared.pane = .accounts
                        openSettings()
                    },
                    addKeyNeedsPro: !pro.mayAddAccount(accountCount: accounts.count)
                )
            case .addApp:
                AddAppSheet(viewModel: viewModel, teamName: current?.name) { app in
                    navigator?.toast = WorkspaceToast(message: ToastMessage(text: AccountsSheetText.added(app)))
                } onSwitchAccount: {
                    openSheet(.accounts)
                }
            }
        }
        .task {
            if startsOpen { isPresented = true }
            #if DEBUG
            // `nav-accounts` and `nav-addapp` open with their sheet showing.
            if let id = NavigationDebugLaunch.opensMenuSheet { sheet = MenuSheet(rawValue: id) }
            #endif
        }
        // The tour's first tip, pointing at the app's row.
        .tourTip(.apps, arrowEdge: .trailing, anchor: showsOthersLine ? .point(UnitPoint(x: 1, y: 0.32)) : .rect(.bounds))
    }

    private var menu: some View {
        AppSwitcherMenu(
            viewModel: viewModel, accounts: accounts, currentAccountID: currentAccountID, indicators: indicators,
            onSelectApp: { app in
                isPresented = false
                viewModel.selectedAppID = app.id
            },
            onAddApp: { openSheet(.addApp) },
            onShowAccounts: { openSheet(.accounts) }
        )
    }

    private var sampleMenu: some View {
        SampleAppMenu(
            app: viewModel.selectedApp, indicators: indicators, backTitle: sample?.backTitle(account: session?.account),
            onSelectApp: { isPresented = false },
            onConnect: { leaveMenu { sample?.connectAccount() } },
            onStartOver: { leaveMenu { sample?.startOver() } },
            onClose: { leaveMenu { sample?.close() } }
        )
    }

    /// Closes the menu before the window under it changes.
    private func leaveMenu(then act: @escaping () -> Void) {
        isPresented = false
        Task { act() }
    }

    private var spokenLabel: String {
        guard isSampleApp, let app = viewModel.selectedApp else { return summary.accessibilityLabel(appName: viewModel.selectedApp?.name) }
        return SampleText.cardSpoken(appName: app.name)
    }

    /// "Sample · Made-up data" in the team's place, the same height.
    private var secondLine: some View {
        HStack(spacing: 5) {
            if isSampleApp {
                SampleMark()
                    .frame(height: 0)
                Text(SampleText.madeUp)
            } else {
                Text(teamLine)
            }
        }
        .font(.subheadline)
        .foregroundStyle(Palette.label2)
        .lineLimit(1)
    }

    private var label: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.banner, style: .continuous)
        return VStack(spacing: 0) {
            HStack(spacing: 9) {
                if let app = viewModel.selectedApp {
                    AppIconTile(name: app.name, icon: app.icon, size: 30)
                } else {
                    SkeletonBlock(width: 30, height: 30, cornerRadius: Radius.menuRow)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(viewModel.selectedApp?.name ?? String(localized: "No app"))
                        .font(.body.weight(.semibold))
                        .lineLimit(1)
                    secondLine
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                // The round control that says the switcher opens a menu.
                Image(systemName: "chevron.up.chevron.down")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.label)
                    .frame(width: 22, height: 22)
                    .background(Palette.raised, in: Circle())
                    .depth(.card)
                    .overlay(Circle().strokeBorder(Palette.separator, lineWidth: 0.5))
            }
            .frame(minHeight: 46)
            if showsOthersLine {
                othersLine
            }
        }
        .padding(.horizontal, Spacing.small)
        .background(isHovered ? Palette.fill2 : Palette.fill1, in: shape)
        .overlay(shape.strokeBorder(Palette.separator, lineWidth: 0.5))
        .contentShape(shape)
        .onHover { isHovered = $0 }
    }

    /// "5 other apps · 2 with suggestions", the suggestions in purple.
    private var othersLine: some View {
        let others = Text(summary.othersText).foregroundStyle(Palette.label2)
        let suggestions = Text(summary.suggestionsText).foregroundStyle(Palette.ai).fontWeight(.semibold)
        return Text("\(others)\(suggestions)")
            .font(.subheadline)
            .lineLimit(1)
            .truncationMode(.tail)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 6)
            .padding(.bottom, 7)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(Palette.separator)
                    .frame(height: 0.5)
            }
    }

    private var showsOthersLine: Bool { showsOthers && !isSampleApp && summary.hasOthers }

    private var current: TeamAccount? {
        accounts.first { $0.id == currentAccountID }
    }

    /// "Northpier Studio · Admin".
    private var teamLine: String {
        guard let current else { return String(localized: "No key") }
        return "\(current.name) · \(current.role)"
    }

    /// The last line, from every other app's count.
    private var summary: AppSwitcherSummary {
        AppSwitcherSummary(others: viewModel.apps.filter { $0.id != viewModel.selectedAppID }.map { app in
            (name: app.name, suggestionCount: indicators(app).suggestionCount)
        })
    }
}
