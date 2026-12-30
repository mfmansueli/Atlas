//
//  TryWordSheet.swift
//  Atlas
//

import SwiftUI

/// "Try a word" (README-DS §25): what the word leaves of the field, what
/// Apple shows for it and, with Apple Ads, its popularity, before it's
/// added. The search is asked once the person stops typing.
struct TryWordSheet: View {
    @Bindable var viewModel: WordsViewModel
    @Environment(\.dismiss) private var dismiss

    private var word: String { viewModel.trying.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var fit: WordFit { viewModel.fit(of: viewModel.trying) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.large) {
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text("Try a word", comment: "kind:title · Check Words, the sheet")
                        .atlasTextStyle(.title2)
                        .accessibilityAddTraits(.isHeader)
                    Text(
                        "See it before you add it. In \(StoreCountryName.phrase(viewModel.country)).",
                        comment: "kind:description · Try a Word; the country, e.g. the United States"
                    )
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                }
                field
                if case .several = fit { EmptyView() } else if !word.isEmpty { facts }
            }
            .padding(Spacing.xLarge)
            Divider()
            HStack(spacing: Spacing.small) {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("words.try.cancel")
                Button {
                    viewModel.add(word)
                } label: {
                    Text("Add to Keywords", comment: "kind:button · Try a Word")
                }
                .primaryButton(isDefault: true)
                .disabled(!fit.canAdd || !viewModel.canEdit)
                .accessibilityIdentifier("words.try.add")
            }
            .buttonBorderShape(.capsule)
            .padding(Spacing.large)
        }
        .frame(width: Metrics.tryWordWidth)
        .task(id: viewModel.trying) { await viewModel.tryWord() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("words.try")
    }

    private var field: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text("Word", comment: "kind:field-label · Try a Word")
                .atlasTextStyle(.callout)
                .fontWeight(.semibold)
                .accessibilityHidden(true)
            TextField(text: $viewModel.trying, prompt: nil) {
                Text("Word", comment: "kind:field-label · Try a Word")
            }
            .labelsHidden()
            .textFieldStyle(.roundedBorder)
            .controlSize(.large)
            .environment(\.layoutDirection, viewModel.locale.isRTL ? .rightToLeft : .leftToRight)
            .accessibilityIdentifier("words.try.word")
            if let text = fit.text {
                Text(text)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(fitColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("words.try.fit")
            }
            if let issue = StoreTextGuidelineCheck.issues(in: word, for: .keywords).first {
                InlineMessage.warning(issue.message)
                    .accessibilityIdentifier("words.try.review")
            }
        }
    }

    private var fitColor: Color {
        if fit.canAdd { return Palette.ok }
        return fit.isProblem ? Palette.err : Palette.label2
    }

    private var facts: some View {
        let reading = viewModel.reading(of: word)
        return VStack(alignment: .leading, spacing: 0) {
            WordTableHeader(showsWord: false, hasPopularity: viewModel.hasPopularity)
            Divider()
            WordColumnsLayout(hasPopularity: viewModel.hasPopularity, isEven: true) {
                if viewModel.hasPopularity {
                    WordPopularityCell(score: viewModel.score(of: word), showsBar: false)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                WordCountCell(reading: reading, count: \.withManyRatings, saysWhy: true)
                    .frame(maxWidth: .infinity, alignment: viewModel.hasPopularity ? .trailing : .leading)
                WordCountCell(reading: reading, count: \.withWordInName)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .atlasTextStyle(.callout)
            .padding(.vertical, Metrics.wordRowPadding)
            if let text = viewModel.tryingText(reading) {
                Text(text)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.xxSmall)
                    .accessibilityIdentifier("words.try.apps")
            }
            if let text = viewModel.tryingMonthText {
                Text(text)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.xxSmall)
                    .accessibilityIdentifier("words.try.month")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(WordRowSpeech.text(
            for: WordRow(word: word, reading: reading, score: viewModel.score(of: word)), hasPopularity: viewModel.hasPopularity
        )))
        .accessibilityIdentifier("words.try.facts")
    }
}
