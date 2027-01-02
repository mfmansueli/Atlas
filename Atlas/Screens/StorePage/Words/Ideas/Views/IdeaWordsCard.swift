//
//  IdeaWordsCard.swift
//  Atlas
//

import SwiftUI

/// "Words for Lumen": Apple's words, by popularity. The ones the app has
/// stay in the list, without a button.
struct IdeaWordsCard: View {
    let viewModel: IdeasViewModel

    var body: some View {
        let rows = viewModel.wordRows
        Card {
            IdeaCardHeader(
                title: String(localized: "Words for \(viewModel.words.page.app.name)", comment: "kind:title · Ideas from Apple, the app's name"),
                text: viewModel.words.tableText()
            ) { viewModel.words.sheet = .country }
            VStack(spacing: 0) {
                IdeaTableHeader(name: String(localized: "Word", comment: "kind:column · Check Words"))
                ForEach(viewModel.showsAllWords ? rows : Array(rows.prefix(IdeasViewModel.shownWords)), content: row)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Words Apple suggests", comment: "kind:accessibility-label · Ideas from Apple, the table"))
            .accessibilityIdentifier("words.ideas.table")
            if !viewModel.showsAllWords, rows.count > IdeasViewModel.shownWords {
                Button {
                    viewModel.showsAllWords = true
                } label: {
                    Text("Show \(rows.count - IdeasViewModel.shownWords) More", comment: "kind:button · shows the rest of the App Review risks")
                }
                .plainButton()
                .atlasTextStyle(.callout)
                .accessibilityIdentifier("words.ideas.more")
            }
            Text(
                "Apple Ads suggests these for your app in \(StoreCountryName.phrase(viewModel.words.country)). Atlas only reads them. Leave out other apps’ names: App Review can reject them.",
                comment: "kind:note · Ideas from Apple, under the words; the country, e.g. the United States"
            )
            .atlasTextStyle(.callout)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("words.ideas.source")
        }
        .accessibilityIdentifier("words.ideas.card")
    }

    private func row(_ row: IdeaRow) -> some View {
        IdeaTableRow(title: row.word, issue: row.issue, score: row.score, speech: row.speech, perform: perform(row)) {
            if let text = row.state.text {
                IdeaStateText(text: text)
            } else if row.state == .fits {
                Button {
                    viewModel.add(row)
                } label: {
                    Text("Add", comment: "kind:button")
                }
                .secondaryButton()
            } else if row.state == .needsRoom {
                MakeRoomButton { viewModel.makeRoom(for: [row.word]) }
            }
        }
        .accessibilityIdentifier("words.idea.\(row.id)")
    }

    private func perform(_ row: IdeaRow) -> (() -> Void)? {
        switch row.state {
        case .fits: { viewModel.add(row) }
        case .needsRoom: { viewModel.makeRoom(for: [row.word]) }
        case .inField, .added, .inName, .inSubtitle, .locked: nil
        }
    }
}
