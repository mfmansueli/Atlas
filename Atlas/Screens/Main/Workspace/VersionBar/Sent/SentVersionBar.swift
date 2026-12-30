//
//  SentVersionBar.swift
//  Atlas
//

import SwiftUI

/// The bar over a page that went to Apple with the version, with the way to
/// take it back or release it (`VersionReleaseButton`, as on the Store
/// Page).
struct SentVersionBar: View {
    let app: StoreApp
    let context: StoreVersionContext
    let page: SentVersionPage
    /// Suggestions for the page that wait until it can change.
    var waiting = 0
    /// Screenshots made since it was sent, not pushed: they wait too.
    var shots = 0

    /// The window's kept models: the version's release is one of them.
    @Environment(WorkspaceSectionModels.self) private var sectionModels: WorkspaceSectionModels?

    var body: some View {
        if let content = SentVersionBarContent(context, page: page, waiting: waiting, shots: shots) {
            VersionBar(tone: content.tone, title: content.title, text: content.text, error: release?.actionError) {
                button(for: content.action)
            }
        }
    }

    /// The release model, while it's about this version.
    private var release: ReleaseViewModel? { sectionModels?.release(of: context) }

    @ViewBuilder
    private func button(for action: SentVersionBarContent.Action) -> some View {
        switch action {
        case .release:
            if let release { VersionReleaseButton(context: context, release: release) }
        case .seeWhy:
            VersionSeeWhyButton()
        case .openAppStoreConnect:
            Link(destination: AppStoreConnectWebPage.distribution(appID: app.id)) {
                Text("Open App Store Connect", comment: "kind:button")
            }
            .secondaryButton()
            .accessibilityIdentifier("versionBar.openAppStoreConnect")
        case .none:
            EmptyView()
        }
    }
}
