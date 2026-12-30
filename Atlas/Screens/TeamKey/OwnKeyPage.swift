//
//  OwnKeyPage.swift
//  Atlas
//

import SwiftUI

/// A section's page as the person's own key can use it (README-DS §27.4):
/// the page itself, or "This page needs a team key" in its place once
/// Apple refused what it reads. With a team key it's the page and nothing
/// else. `OwnKeyReadOnlyBar` goes above it.
struct OwnKeyPage<Page: View>: View {
    let section: AppWorkspaceSection
    let appID: StoreApp.ID
    @ViewBuilder let page: Page

    /// Nil in previews and scenes without a key.
    @Environment(AppSession.self) private var session: AppSession?
    @Environment(AnalyticsStore.self) private var analytics: AnalyticsStore?
    @Environment(WorkspaceNavigator.self) private var navigator

    var body: some View {
        Group {
            if refusals.cannotRead(section, appID: appID, keyID: keyID) {
                NeedsTeamKeyView(topic: .page(section))
            } else {
                page
            }
        }
        .environment(\.appStoreConnectKeyKind, keyKind)
        .onChange(of: keyKind, initial: true) { analytics?.keyMayReadSales = keyKind.canReadSales }
        // Refresh asks Apple again for what it refused.
        .onChange(of: navigator.refreshCount) { refusals.forget(keyID: keyID) }
    }

    private var refusals: OwnKeyRefusals { .shared }
    private var keyID: String? { session?.credentials?.keyID }
    private var keyKind: AppStoreConnectKeyKind { session?.credentials?.kind ?? .team }
}
