//
//  NeedsTeamKeyView.swift
//  Atlas
//

import AppKit
import SwiftUI

/// In the place of a page or view the person's own key can't read
/// (README-DS §27.4, board 113 `co-an`): what needs a team key and what
/// still works, Copy a Message for Your Admin and Add a Team Key…. The
/// page stays in the sidebar and the view in its row.
struct NeedsTeamKeyView: View {
    let topic: NeedsTeamKeyTopic

    @Environment(AppSession.self) private var session: AppSession?
    @Environment(ProGate.self) private var pro: ProGate?
    @Environment(WorkspaceNavigator.self) private var navigator: WorkspaceNavigator?

    var body: some View {
        ScrollView {
            EmptyStateView(topic.title, systemImage: "key", text: topic.text, size: .inline) {
                // One under the other when longer texts don't fit in a row.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.medium) { buttons }
                    VStack(spacing: Spacing.small) { buttons }
                }
            }
            .accessibilityIdentifier(topic.identifier)
        }
        .leavesChatRoom()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.content)
    }

    @ViewBuilder private var buttons: some View {
        Button(NeedsTeamKeyCopy.copyMessage, action: copyMessage)
            .secondaryButton()
            .fixedSize()
            .accessibilityIdentifier("needsTeamKey.copyMessage")
        Button(NeedsTeamKeyCopy.addTeamKey, action: addTeamKey)
            .plainButton()
            .fixedSize()
            .accessibilityIdentifier("needsTeamKey.addTeamKey")
    }

    private func copyMessage() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(topic.adminMessage, forType: .string)
        navigator?.toast = WorkspaceToast(message: ToastMessage(text: NeedsTeamKeyCopy.copied))
    }

    /// In Free, a second key opens the paywall first.
    private func addTeamKey() {
        guard let session else { return }
        pro.requireNewAccount(accountCount: session.keys.count) { session.addTeamKey() }
    }
}

#Preview {
    NeedsTeamKeyView(topic: .subscriptions)
        .frame(width: 900, height: 560)
}
