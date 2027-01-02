//
//  IdeasProblemNote.swift
//  Atlas
//

import SwiftUI

/// Why a list of ideas didn't come, with what helps: another key, or asking
/// again. Apple's own words are under Details.
struct IdeasProblemNote: View {
    let title: String
    let error: AppleAdsError
    let viewModel: IdeasViewModel

    var body: some View {
        WordsNote(title: title, text: error.ideasCopy.summary, needsPerson: error.needsNewConnection) {
            HStack(spacing: Spacing.small) {
                if error.needsNewConnection {
                    Button {
                        viewModel.words.sheet = .connect
                    } label: {
                        Text("Connect Again…", comment: "kind:button · Check Words, Apple Ads refused the key")
                    }
                    .secondaryButton()
                    .accessibilityIdentifier("words.ideas.connectAgain")
                } else {
                    Button("Try Again", action: viewModel.tryAgain)
                        .secondaryButton()
                        .accessibilityIdentifier("words.ideas.tryAgain")
                }
                if let details = error.ideasCopy.details { AppleAdsDetailsButton(details: details) }
            }
        }
    }
}
