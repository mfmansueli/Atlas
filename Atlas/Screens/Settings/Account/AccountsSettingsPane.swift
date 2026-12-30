//
//  AccountsSettingsPane.swift
//  Atlas
//

import SwiftUI

/// Settings → Accounts (board 48): every saved key with its role and what
/// that role can't do, Test Connection, Remove… (asked in place, on that
/// key) and Add Another Key…; then the vendor number Analytics reads sales
/// with, and Apple Ads for Check Words. Right-click a key to use it or
/// rename it; the API doesn't share team names, so each key is named here.
struct AccountsSettingsPane: View {
    @Environment(AppSession.self) private var session
    @Environment(\.keyChecker) private var keyChecker
    @Environment(ProGate.self) private var pro: ProGate?
    /// The Sample App (README-DS §29); nil in previews.
    @Environment(SampleSession.self) private var sample: SampleSession?
    @State private var viewModel: AccountSettingsViewModel?
    @State private var removing: String?
    @State private var renaming: AppStoreConnectCredentials?
    @State private var draftName = ""
    @State private var isAddingKey = false
    /// "Add a Team Key…" opens the sheet on a team key.
    @State private var addingKeyKind: AppStoreConnectKeyKind?

    init(removingKeyID: String? = nil) {
        _removing = State(initialValue: removingKeyID)
    }

    var body: some View {
        Form {
            SettingsPaneHeader(pane: .accounts, subtitle: showsOnlySample ? SampleText.accountsSubtitle : nil)
            if let sample, sample.isOpen {
                AccountsSampleSections(sample: sample, account: session.account)
            }
            if let viewModel, !showsOnlySample {
                keysSection(viewModel)
                AccountsSalesSection(session: session) { addKey(viewModel, kind: .team) }
                LinksAndKeywordsSection(session: session)
            }
        }
        .formStyle(.grouped)
        .task {
            if viewModel == nil { viewModel = AccountSettingsViewModel(session: session, checker: keyChecker) }
        }
        .alert("Rename Key", isPresented: isRenaming, presenting: renaming) { credentials in
            TextField(viewModel?.teamNameFromAppStoreConnect(for: credentials.keyID) ?? String(localized: "Team name"), text: $draftName)
            Button("Rename") { viewModel?.rename(keyID: credentials.keyID, to: draftName) }
            Button("Cancel", role: .cancel) {}
        } message: { credentials in
            Text(renameMessage(for: credentials.keyID))
        }
        .sheet(isPresented: $isAddingKey) {
            AddKeySheet(keyKind: addingKeyKind)
        }
    }

    /// The sample is open and there's no account to show under it.
    private var showsOnlySample: Bool { sample?.isOpen == true && session.keys.isEmpty }

    private func keysSection(_ viewModel: AccountSettingsViewModel) -> some View {
        Section {
            if viewModel.keys.isEmpty {
                Text("No keys yet. Connect one from the main window, or add one here.")
                    .foregroundStyle(Palette.label2)
            }
            ForEach(viewModel.keys, id: \.keyID) { credentials in
                row(credentials, viewModel: viewModel)
                if removing == credentials.keyID {
                    AccountRemovalPanel(
                        name: viewModel.account(for: credentials).name, appCount: viewModel.check(for: credentials.keyID)?.appCount
                    ) {
                        removing = nil
                    } onRemove: {
                        removing = nil
                        viewModel.remove(keyID: credentials.keyID)
                    }
                }
            }
            addKeyRow(viewModel)
        } header: {
            Text("App Store Connect keys")
        }
    }

    private func row(_ credentials: AppStoreConnectCredentials, viewModel: AccountSettingsViewModel) -> some View {
        let keyID = credentials.keyID
        return SavedKeyRow(
            credentials: credentials,
            account: viewModel.account(for: credentials),
            // The sample covers the account while it's open.
            isInUse: viewModel.isInUse(keyID) && sample?.isOpen != true,
            isTesting: viewModel.isTesting(keyID),
            check: viewModel.check(for: keyID),
            failure: viewModel.failure(for: keyID),
            onTest: { Task { await viewModel.test(keyID: keyID) } },
            onRemove: { removing = keyID }
        )
        .contextMenu {
            Button("Use This Key", systemImage: "checkmark.circle") { viewModel.use(keyID: keyID) }
                .disabled(viewModel.isInUse(keyID))
            Button("Rename…", systemImage: "pencil") {
                draftName = credentials.teamName ?? ""
                renaming = credentials
            }
            Divider()
            Button("Remove…", systemImage: "trash", role: .destructive) { removing = keyID }
        }
    }

    private func addKeyRow(_ viewModel: AccountSettingsViewModel) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            HStack(spacing: Spacing.small) {
                Button {
                    addKey(viewModel, kind: nil)
                } label: {
                    HStack(spacing: Spacing.xSmall) {
                        Label("Add Another Key…", systemImage: "plus")
                        if !pro.mayAddAccount(accountCount: viewModel.keys.count) { ProChip() }
                    }
                }
                .accessibilityIdentifier("settings.addKey")
                if pro?.isFree == true {
                    Text("More than one account is part of Atlas Pro.")
                        .font(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .accessibilityIdentifier("settings.addKey.pro")
                }
            }
            if let message = viewModel.errorMessage {
                InlineMessage.error(message)
            }
        }
    }

    /// In Free, with a key saved, the paywall opens first.
    private func addKey(_ viewModel: AccountSettingsViewModel, kind: AppStoreConnectKeyKind?) {
        addingKeyKind = kind
        pro.requireNewAccount(accountCount: viewModel.keys.count, inSettings: true) { isAddingKey = true }
    }

    private func renameMessage(for keyID: String) -> String {
        guard let name = viewModel?.teamNameFromAppStoreConnect(for: keyID) else {
            return String(localized: "App Store Connect didn’t share this team’s name. Name the key yourself.")
        }
        return String(localized: "Leave it empty to use “\(name)”, the team’s name in App Store Connect.")
    }

    private var isRenaming: Binding<Bool> {
        Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })
    }
}
