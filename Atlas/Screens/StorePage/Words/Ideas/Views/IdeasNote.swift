//
//  IdeasNote.swift
//  Atlas
//

import SwiftUI

/// The one note over the ideas: the pause Apple asked for, what didn't come,
/// or that every idea needs more room than the field has.
struct IdeasNote: View {
    let viewModel: IdeasViewModel

    var body: some View {
        if let pause = viewModel.pause {
            WordsNote(title: pause.title, text: pause.text)
                .accessibilityIdentifier("words.ideas.pause")
        } else if let error = viewModel.problems[.words] {
            IdeasProblemNote(
                title: String(localized: "The ideas didn’t come", comment: "kind:title · Ideas from Apple"), error: error, viewModel: viewModel
            )
            .accessibilityIdentifier("words.ideas.problem")
        } else if let error = viewModel.scoreProblem {
            IdeasProblemNote(
                title: String(localized: "The popularity score didn’t come", comment: "kind:title · Check Words, Apple Ads refused or didn't answer"),
                error: error, viewModel: viewModel
            )
            .accessibilityIdentifier("words.ideas.problem")
        } else if viewModel.needsRoom {
            WordsNote(
                title: viewModel.roomTitle,
                text: String(
                    localized: "Every idea here needs more. Make Room… lets you choose a word to take out.",
                    comment: "kind:description · Ideas from Apple, no word fits"
                )
            )
            .accessibilityIdentifier("words.ideas.room")
        }
    }
}
