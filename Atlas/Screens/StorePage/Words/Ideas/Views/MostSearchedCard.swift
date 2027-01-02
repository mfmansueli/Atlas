//
//  MostSearchedCard.swift
//  Atlas
//

import SwiftUI

/// "Most searched in Lifestyle": what people search most in a category, in
/// one country and week, highest score first. Every app's words, so none has
/// a button.
struct MostSearchedCard: View {
    let viewModel: IdeasViewModel
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Metrics.wordNoteSpacing) {
                Text(title)
                    .atlasTextStyle(.title3)
                    .foregroundStyle(Palette.label)
                    .accessibilityAddTraits(.isHeader)
                if let list = viewModel.mostSearched, !list.words.isEmpty {
                    Text(
                        "\(WordsCountries.name(of: viewModel.words.country)) · week of \(list.week.title())",
                        comment: "kind:description · Ideas from Apple; a country, then e.g. December 20 to 26"
                    )
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            content
            HStack {
                Spacer(minLength: 0)
                Button {
                    viewModel.words.sheet = .category
                } label: {
                    Text("Change Category…", comment: "kind:button · Ideas from Apple")
                }
                .secondaryButton()
                .fixedSize()
                .accessibilityIdentifier("words.changeCategory")
            }
        }
        .accessibilityIdentifier("words.category")
    }

    private var title: String {
        viewModel.genre.map { String(localized: "Most searched in \($0.name)", comment: "kind:title · Ideas from Apple; an App Store category") }
            ?? String(localized: "Most searched in a category", comment: "kind:title · Ideas from Apple, before one is chosen")
    }

    @ViewBuilder
    private var content: some View {
        if let error = viewModel.problems[.category] {
            message(error.ideasCopy.summary)
            Button("Try Again", action: viewModel.tryAgain)
                .plainButton()
                .atlasTextStyle(.callout)
                .accessibilityIdentifier("words.category.tryAgain")
        } else if viewModel.isReading(.category) {
            SkeletonRows(count: IdeasViewModel.shownInCategory, tile: nil, lines: 1)
                .loadingSkeleton(
                    LoadingMessage(
                        spoken: String(localized: "Asking Apple Ads for the most searched words", comment: "kind:accessibility-label · Ideas from Apple")
                    ),
                    identifier: "words.category.loading"
                )
        } else if viewModel.categoryRows.isEmpty {
            message(emptyText)
        } else {
            rows
            Text("For all apps, not only yours.", comment: "kind:note · Ideas from Apple, under a category's words")
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var emptyText: String {
        if let genre = viewModel.genre {
            return String(
                localized: "Apple Ads has no list for \(genre.name) in \(StoreCountryName.phrase(viewModel.words.country)).",
                comment: "kind:empty-state · Ideas from Apple; a category and a country"
            )
        }
        if let category = viewModel.categoryWithoutList {
            return String(localized: "Apple Ads has no list for \(category). Choose another category.", comment: "kind:empty-state · Ideas from Apple; the app's category")
        }
        return String(localized: "Choose a category to see its words.", comment: "kind:empty-state · Ideas from Apple, the app's category isn't known")
    }

    private func message(_ text: String) -> some View {
        Text(text)
            .atlasTextStyle(.callout)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("words.category.message")
    }

    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(viewModel.categoryRows) { row in
                HStack(spacing: Spacing.small) {
                    Text(row.word)
                        .fontWeight(.semibold)
                        .fixedSize(horizontal: false, vertical: true)
                    if let text = row.state.text { Pill(text: text).fixedSize() }
                    Spacer(minLength: 0)
                    WordPopularityCell(score: row.score, showsBar: false)
                        .fontWeight(.semibold)
                }
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label)
                .padding(.vertical, Metrics.categoryRowPadding)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(speech(of: row)))
                .accessibilityIdentifier("words.category.\(row.id)")
                Rectangle()
                    .fill(contrast == .increased ? Palette.separator2 : Palette.separator)
                    .frame(height: 0.5)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(title))
        .accessibilityIdentifier("words.category.table")
    }

    /// "journal, popularity 62, in your field. Most searched in Lifestyle".
    private func speech(of row: IdeaRow) -> String {
        "\(row.factsSpeech). \(title)"
    }
}
