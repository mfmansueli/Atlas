//
//  ConnectFoundKeyForm.swift
//  Atlas
//

import SwiftUI

/// Connect once Atlas has looked in Downloads (board 102): one column of
/// the found-key card, why Apple refused it, and only the fields still
/// needed: the Issuer ID, and the Key ID when the file's name doesn't give
/// it. A key file dropped anywhere on it is taken as if chosen.
struct ConnectFoundKeyForm: View {
    @Bindable var viewModel: ConnectViewModel
    let state: FoundFileState
    let focusedField: FocusState<ConnectViewModel.Field?>.Binding
    var showsHints = true
    let onChooseFile: () -> Void
    let onDrop: (URL) -> Void

    /// The column's width on the board.
    static let width: CGFloat = 620

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            ConnectFoundKeyCard(viewModel: viewModel, state: state, onChooseFile: onChooseFile)
            if let failure = viewModel.failure {
                if failure == .roleTooLow {
                    ConnectKeyRoleBanner()
                } else {
                    ConnectFailureBanner(failure: failure) { viewModel.startConnect() }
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
        .frame(maxWidth: Self.width)
        .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first else { return false }
            onDrop(url)
            return true
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("connect.foundKeyForm")
    }
}
