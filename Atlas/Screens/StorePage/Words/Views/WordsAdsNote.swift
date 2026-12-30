//
//  WordsAdsNote.swift
//  Atlas
//

import SwiftUI

/// Apple Ads under the word's apps: how to add Apple's popularity score,
/// or why it isn't coming. Nothing while it works.
struct WordsAdsNote: View {
    let viewModel: WordsViewModel

    var body: some View {
        if !viewModel.hasPopularity {
            WordsNote(
                title: String(localized: "Add Apple’s popularity score", comment: "kind:title · Check Words, Apple Ads isn't connected"),
                text: String(localized: "From Apple Ads, with its own account and key.", comment: "kind:description · Check Words, Apple Ads isn't connected")
            ) {
                Button {
                    viewModel.sheet = .connect
                } label: {
                    Text("Connect Apple Ads…", comment: "kind:button · Check Words")
                }
                .secondaryButton()
                .accessibilityIdentifier("words.connectAds")
            }
            .accessibilityIdentifier("words.ads")
        } else if let error = viewModel.popularityError {
            WordsNote(
                title: String(localized: "The popularity score didn’t come", comment: "kind:title · Check Words, Apple Ads refused or didn't answer"),
                text: error.connectedCopy.summary, needsPerson: error.needsNewConnection
            ) {
                HStack(spacing: Spacing.small) {
                    if error.needsNewConnection {
                        Button {
                            viewModel.sheet = .connect
                        } label: {
                            Text("Connect Again…", comment: "kind:button · Check Words, Apple Ads refused the key")
                        }
                        .secondaryButton()
                        .accessibilityIdentifier("words.connectAds")
                    } else {
                        Button("Try Again", action: viewModel.tryAgain)
                            .secondaryButton()
                            .accessibilityIdentifier("words.ads.tryAgain")
                    }
                    if let details = error.connectedCopy.details { AppleAdsDetailsButton(details: details) }
                }
            }
            .accessibilityIdentifier("words.ads")
        }
    }
}
