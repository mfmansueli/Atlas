//
//  IdeasTab.swift
//  Atlas
//

import SwiftUI

/// Ideas from Apple (README-DS §36): the words for the app, the phrases, and
/// beside them, or below on a narrow page, what people search most in a
/// category. Apple's, so nothing here is purple.
struct IdeasTab: View {
    let viewModel: IdeasViewModel

    var body: some View {
        if !viewModel.words.hasPopularity {
            IdeasConnectCard { viewModel.words.sheet = .connect }
        } else if viewModel.isAsking {
            IdeasLoadingView()
        } else {
            SideColumnLayout(
                sideWidth: Metrics.wordAppsWidth, minimumMainWidth: Metrics.wordTableMinWidth,
                spacing: Metrics.wordColumnsSpacing, stacksSideBelow: true, stackedSpacing: Metrics.wordCardSpacing
            ) {
                VStack(spacing: Metrics.wordCardSpacing) {
                    IdeasNote(viewModel: viewModel)
                    words
                    phrases
                }
                if !hidesCategory { MostSearchedCard(viewModel: viewModel) }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("words.ideas")
        }
    }

    /// What stopped the words stopped the category too, and the note over
    /// them says it once.
    private var hidesCategory: Bool {
        viewModel.problems[.words] != nil && viewModel.problems[.words] == viewModel.problems[.category]
    }

    @ViewBuilder
    private var words: some View {
        if viewModel.hasNoIdeas {
            NoIdeasCard(appName: viewModel.words.page.app.name, country: viewModel.words.country) { viewModel.words.sheet = .country }
        } else if viewModel.isReading(.words) {
            SkeletonCard()
        } else if !viewModel.wordRows.isEmpty {
            IdeaWordsCard(viewModel: viewModel)
        }
    }

    @ViewBuilder
    private var phrases: some View {
        if !viewModel.phraseRows.isEmpty {
            IdeaPhrasesCard(viewModel: viewModel)
        } else if viewModel.isReading(.phrases) {
            SkeletonCard(height: nil, lines: 2)
        } else if let error = viewModel.problems[.phrases], viewModel.problems[.words] == nil, viewModel.scoreProblem == nil {
            IdeasProblemNote(
                title: String(localized: "The phrases didn’t come", comment: "kind:title · Ideas from Apple"), error: error, viewModel: viewModel
            )
            .accessibilityIdentifier("words.phrases.problem")
        }
    }
}
