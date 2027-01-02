//
//  WordsFieldCard.swift
//  Atlas
//

import SwiftUI

/// The Keywords field as chips, over both tabs: which language's they are, how
/// much of the field they use, and Add a Word…. A chip shows its word's apps;
/// right-click one to take it out. Edit as Text goes back to the field.
struct WordsFieldCard: View {
    let viewModel: WordsViewModel

    var body: some View {
        Card {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                VStack(alignment: .leading, spacing: Metrics.wordNoteSpacing) {
                    Text(ListingField.keywords.title)
                        .atlasTextStyle(.title3)
                        .foregroundStyle(Palette.label)
                        .accessibilityAddTraits(.isHeader)
                    Text("\(viewModel.locale.name) · only App Store search reads them", comment: "kind:description · Check Words, the language and what keywords are")
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Pill(text: viewModel.countText, style: countStyle)
                    .fixedSize()
                    .accessibilityIdentifier("words.count")
                if viewModel.isPending {
                    Pill(text: String(localized: "Not pushed"), style: .accent)
                        .fixedSize()
                        .accessibilityIdentifier("words.notPushed")
                }
            }
            chips
            if let reason = viewModel.lockReason {
                Text(reason)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("words.locked")
            } else {
                Button(action: viewModel.editAsText) {
                    Text("Edit as Text", comment: "kind:button · Check Words, back to the Keywords field")
                }
                .plainButton()
                .atlasTextStyle(.callout)
                .disabled(!viewModel.canEdit)
                .accessibilityIdentifier("words.editAsText")
            }
        }
        .accessibilityIdentifier("words.field")
    }

    private var countStyle: PillStyle {
        if viewModel.isOverLimit { return .danger }
        return viewModel.isNearLimit ? .warning : .neutral
    }

    private var isInIdeas: Bool { viewModel.tab == .ideas }

    private var chips: some View {
        FlowLayout(spacing: Metrics.wordChipSpacing) {
            ForEach(viewModel.words, id: \.self) { word in
                WordChip(word: word, state: state(of: word)) { viewModel.showApps(of: word) }
                    .contextMenu {
                        Button(role: .destructive) {
                            viewModel.remove(word)
                        } label: {
                            Text("Remove “\(word)”", comment: "kind:menu-item · Check Words, takes a word out of the keywords")
                        }
                        .disabled(!viewModel.canEdit)
                    }
                    .accessibilityAction(named: Text("Remove “\(word)”", comment: "kind:menu-item · Check Words, takes a word out of the keywords")) {
                        viewModel.remove(word)
                    }
            }
            // A suggestion's card is in the other tab.
            ForEach(isInIdeas ? [] : viewModel.swap?.added ?? [], id: \.self) { word in
                WordChip(word: word, state: isShown(word) ? .suggestedInShown : .suggestedIn) { viewModel.pick(word) }
            }
            WordAddChip { viewModel.sheet = .tryWord }
                .disabled(!viewModel.canEdit)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(viewModel.fieldSpeech))
        .accessibilityIdentifier("words.chips")
    }

    private func state(of word: String) -> WordChipState {
        if isInIdeas { return viewModel.isAdded(word) ? .added : .plain }
        if viewModel.swap?.removed.contains(word) == true { return .suggestedOut }
        return isShown(word) ? .chosen : .plain
    }

    private func isShown(_ word: String) -> Bool {
        viewModel.shownWord.map(StoreSearchQuery.key) == StoreSearchQuery.key(word)
    }
}
