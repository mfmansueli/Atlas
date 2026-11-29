//
//  ConnectFoundKeyCard.swift
//  Atlas
//

import SwiftUI

/// The key Atlas found in Downloads, on Connect (board 102, scenes `h`,
/// `h-use`, `h-check`, `h-err`, `h-none`): Use It and Choose Another…;
/// once used, green, with Change; grey while Apple checks it; the refused
/// file with Choose Another…; and with nothing found, where to make one,
/// Open App Store Connect and Choose File….
struct ConnectFoundKeyCard: View {
    let viewModel: ConnectViewModel
    let state: FoundFileState
    let onChooseFile: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        FoundFileCard(state: state, title: title, hint: hint) {
            actions
        }
    }

    private var found: FoundKeyFile? { viewModel.downloadsKey?.file }

    private var title: String {
        switch state {
        case .found: FoundKeyCopy.foundTitle(found?.fileName ?? "")
        case .used: FoundKeyCopy.usedTitle(fileName: viewModel.privateKey?.fileName ?? "", keyID: viewModel.keyID)
        case .checking: FoundKeyCopy.checkingTitle
        case .failed: FoundKeyCopy.usedTitle(fileName: viewModel.refusedKey?.fileName ?? "", keyID: viewModel.keyID)
        case .missing: FoundKeyCopy.missingTitle
        }
    }

    private var hint: String? {
        switch state {
        case .found: FoundKeyCopy.foundHint(keyID: found?.keyID, downloadedAt: found?.downloadedAt)
        case .used: FoundKeyCopy.usedHint
        case .checking: FoundKeyCopy.checkingHint
        case .failed: viewModel.refusedKey == found?.key ? FoundKeyCopy.fromDownloads : nil
        case .missing: FoundKeyCopy.missingHint
        }
    }

    @ViewBuilder
    private var actions: some View {
        switch state {
        case .found:
            Button(FoundKeyCopy.chooseAnother, action: onChooseFile)
                .plainButton()
                .accessibilityIdentifier("connect.found.chooseAnother")
            Button(FoundKeyCopy.useIt) { viewModel.useFoundKey() }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("connect.found.useIt")
        case .used:
            Button(FoundKeyCopy.change) { viewModel.removeKey() }
                .plainButton()
                .accessibilityIdentifier("connect.found.change")
        case .checking:
            EmptyView()
        case .failed:
            Button(FoundKeyCopy.chooseAnother, action: onChooseFile)
                .plainButton()
                .accessibilityIdentifier("connect.found.chooseAnother")
        case .missing:
            Button(FoundKeyCopy.openAppStoreConnect) { openURL(ConnectBeforeYouStart.integrationsURL) }
                .secondaryButton()
                .accessibilityIdentifier("connect.openAppStoreConnect")
            Button(FoundKeyCopy.chooseFile, action: onChooseFile)
                .secondaryButton()
                .accessibilityIdentifier("connect.found.chooseFile")
        }
    }
}
