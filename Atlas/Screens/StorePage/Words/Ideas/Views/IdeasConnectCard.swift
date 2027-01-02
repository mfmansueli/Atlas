//
//  IdeasConnectCard.swift
//  Atlas
//

import SwiftUI

/// Ideas from Apple without Apple Ads: what it brings, and that Atlas only
/// reads there.
struct IdeasConnectCard: View {
    let onConnect: () -> Void

    var body: some View {
        Card {
            EmptyStateView(
                String(localized: "Connect Apple Ads for ideas", comment: "kind:title · Ideas from Apple, Apple Ads isn't connected"),
                systemImage: "magnifyingglass",
                text: String(
                    localized: "Apple suggests words and phrases for your app, with its popularity score. You don’t need to run an ad.",
                    comment: "kind:empty-state · Ideas from Apple, Apple Ads isn't connected"
                ),
                note: String(
                    localized: "Atlas only reads. It never makes or changes an ad.", comment: "kind:note · Ideas from Apple, Apple Ads isn't connected"
                ),
                size: .inline
            ) {
                Button(action: onConnect) {
                    Text("Connect Apple Ads…", comment: "kind:button · Check Words")
                }
                .primaryButton()
                .buttonBorderShape(.capsule)
                .accessibilityIdentifier("words.ideas.connect")
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("words.ideas.off")
    }
}

#Preview {
    IdeasConnectCard {}
        .padding()
        .frame(width: 720)
}
