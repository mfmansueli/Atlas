//
//  ConnectFoundKeyForm.swift
//  Atlas
//

import SwiftUI

/// Connect once Atlas has looked in Downloads (board 102): one column of
/// the found-key card, why Apple refused it, and only the fields still
/// needed: the Issuer ID, and the Key ID when the file's name doesn't give
/// it. An own key (board 113) needs the file alone: the form says so, or
/// says how to make one. A key file dropped anywhere on it is taken as if
/// chosen.
struct ConnectFoundKeyForm: View {
    @Bindable var viewModel: ConnectViewModel
    let state: FoundFileState
    let focusedField: FocusState<ConnectViewModel.Field?>.Binding
    var showsHints = true
    let onChooseFile: () -> Void
    let onDrop: (URL) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            if isOwnKey, state == .missing {
                OwnKeyStepsCard(onChooseFile: onChooseFile)
            } else {
                ConnectFoundKeyCard(viewModel: viewModel, state: state, onChooseFile: onChooseFile)
            }
            if let failure = viewModel.failure {
                if failure == .roleTooLow {
                    ConnectKeyRoleBanner(kind: viewModel.keyKind)
                } else {
                    ConnectFailureBanner(failure: failure, kind: viewModel.keyKind) { viewModel.startConnect() }
                }
            }
            if viewModel.rejectedFileName != nil {
                InlineMessage.error(CredentialsIssue.unreadablePrivateKey.message)
                    .accessibilityIdentifier("connect.rejectedFile")
            }
            if let message = viewModel.importErrorMessage {
                InlineMessage.error(message)
                    .accessibilityIdentifier("connect.importError")
            }
            if !isOwnKey || viewModel.showsKeyIDField { fields }
            if isOwnKey, state != .missing, !viewModel.showsKeyIDField {
                QuietNote(title: OwnKeyCopy.onlyThingTitle, message: OwnKeyCopy.onlyThingMessage)
                    .accessibilityIdentifier("connect.own.onlyThing")
            }
        }
        .frame(maxWidth: SetupStepMetrics.column)
        .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first else { return false }
            onDrop(url)
            return true
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("connect.foundKeyForm")
    }

    private var isOwnKey: Bool { viewModel.keyKind == .individual }

    /// What the file doesn't say: a team key's Issuer ID, and the Key ID
    /// of a renamed file.
    private var fields: some View {
        Card(padding: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                if !isOwnKey {
                    ConnectFormField(
                        title: "Issuer ID",
                        hint: "top of the Integrations page",
                        showsHint: showsHints,
                        text: $viewModel.issuerID,
                        prompt: "69a6de70-0000-0000-0000-000000000000",
                        looksRight: viewModel.issuerIDLooksRight,
                        issue: viewModel.issuerIDIssue,
                        identifier: "connect.issuerIDField"
                    )
                    .focused(focusedField, equals: .issuerID)
                }
                if viewModel.showsKeyIDField {
                    ConnectFormField(
                        title: "Key ID",
                        hint: "next to your key",
                        showsHint: showsHints,
                        text: $viewModel.keyID,
                        prompt: "2X9R4HXF34",
                        looksRight: viewModel.keyIDLooksRight,
                        issue: viewModel.keyIDIssue,
                        identifier: "connect.keyIDField"
                    )
                    .focused(focusedField, equals: .keyID)
                }
            }
        }
    }
}
