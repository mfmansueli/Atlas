//
//  StorePageReadCard.swift
//  Atlas
//

import SwiftUI

/// A version's texts to read (README-DS §20): one card with a row per
/// text. No borders around them, so nothing looks like it can be changed;
/// each can be selected and copied. On the App Store tab Promotional Text
/// is the exception: Edit Now opens it in place.
struct StorePageReadCard: View {
    let viewModel: StorePageViewModel
    let locale: StoreLocale

    var body: some View {
        let texts = viewModel.readTexts(in: locale)
        ScrollView {
            Card(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(texts) { text in
                        row(text)
                            .padding(.vertical, Metrics.readTextPadding)
                        if text != texts.last { Divider() }
                    }
                }
                .padding(.horizontal, Spacing.large)
                .padding(.vertical, Spacing.xxSmall)
            }
            // Room for the card's edge and shadow.
            .padding(Spacing.tiny)
            .padding(.bottom, Spacing.large)
        }
        .leavesChatRoom()
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storePage.readTexts")
    }

    @ViewBuilder
    private func row(_ text: StorePageReadText) -> some View {
        if viewModel.tab == .live, viewModel.canEdit(text.field, in: locale) {
            LivePromotionalTextRow(viewModel: viewModel, text: text)
                .id(text.language)
        } else {
            // While Apple has the version its words can still be checked.
            StorePageReadRow(text: text) {
                if text.field == .keywords, viewModel.tab == .next {
                    CheckWordsButton(viewModel: viewModel, locale: locale)
                }
            }
        }
    }
}
