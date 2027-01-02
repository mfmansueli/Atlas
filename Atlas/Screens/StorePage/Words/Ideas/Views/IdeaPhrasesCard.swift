//
//  IdeaPhrasesCard.swift
//  Atlas
//

import SwiftUI

/// "Phrases people search": each phrase with the words of it the app has,
/// and a button that adds only the others.
struct IdeaPhrasesCard: View {
    let viewModel: IdeasViewModel

    var body: some View {
        let rows = viewModel.phraseRows
        Card {
            IdeaCardHeader(
                title: String(localized: "Phrases people search", comment: "kind:title · Ideas from Apple"),
                text: String(
                    localized: "Apple asks you not to repeat words, so add only the ones you don’t have.",
                    comment: "kind:description · Ideas from Apple, phrases"
                ),
                onChangeCountry: changeCountry
            )
            VStack(spacing: 0) {
                IdeaTableHeader(name: String(localized: "Phrase", comment: "kind:column · Ideas from Apple"))
                ForEach(viewModel.showsAllPhrases ? rows : Array(rows.prefix(IdeasViewModel.shownPhrases)), content: row)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Phrases Apple suggests", comment: "kind:accessibility-label · Ideas from Apple, the table"))
            .accessibilityIdentifier("words.phrases.table")
            if !viewModel.showsAllPhrases, rows.count > IdeasViewModel.shownPhrases {
                Button {
                    viewModel.showsAllPhrases = true
                } label: {
                    Text("Show \(rows.count - IdeasViewModel.shownPhrases) More", comment: "kind:button · shows the rest of the App Review risks")
                }
                .plainButton()
                .atlasTextStyle(.callout)
                .accessibilityIdentifier("words.phrases.more")
            }
            Text("Apple’s phrases can be from any country or language.", comment: "kind:note · Ideas from Apple, under the phrases")
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityIdentifier("words.phrases.card")
    }

    /// The button is on the words' card, or here when Apple gave none.
    private var changeCountry: (() -> Void)? {
        guard viewModel.wordRows.isEmpty, !viewModel.hasNoIdeas else { return nil }
        return { viewModel.words.sheet = .country }
    }

    private func row(_ row: PhraseRow) -> some View {
        IdeaTableRow(title: row.phrase, caption: row.text, score: row.score, speech: row.speech, perform: perform(row)) {
            switch row.state {
            case .nothingToAdd: IdeaStateText(text: PhraseState.nothingToAddText)
            case .fits: addButton(row)
            case .needsRoom: MakeRoomButton { viewModel.makeRoom(for: row.missing) }
            case .locked: EmptyView()
            }
        }
        .accessibilityIdentifier("words.phrase.\(row.id)")
    }

    /// Without the word's name when a long one doesn't fit its column.
    private func addButton(_ row: PhraseRow) -> some View {
        ViewThatFits(in: .horizontal) {
            Button(row.addTitle) { viewModel.add(row) }
                .secondaryButton()
                .lineLimit(1)
                .fixedSize()
            Button {
                viewModel.add(row)
            } label: {
                Text("Add", comment: "kind:button")
            }
            .secondaryButton()
            .fixedSize()
        }
        .help(row.addTitle)
    }

    private func perform(_ row: PhraseRow) -> (() -> Void)? {
        switch row.state {
        case .fits: { viewModel.add(row) }
        case .needsRoom: { viewModel.makeRoom(for: row.missing) }
        case .nothingToAdd, .locked: nil
        }
    }
}
