//
//  SubmitSuggestedText.swift
//  Atlas
//

import SwiftUI

/// A suggested What's New: who suggested it, why, what's there now and the
/// text. Accept and Continue in the footer takes it.
struct SubmitSuggestedText: View {
    let suggestion: FieldSuggestion
    let locale: StoreLocale

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            FlowLayout(spacing: Spacing.small) {
                Pill(text: String(localized: "Suggested"), style: .machineTranslated)
                    .fixedSize()
                SuggestionSourceTag(source: suggestion.source)
                if !suggestion.reason.isEmpty {
                    Text(suggestion.reason)
                        .atlasTextStyle(.callout)
                }
            }
            Grid(alignment: .topLeading, horizontalSpacing: Spacing.medium, verticalSpacing: Spacing.xSmall) {
                GridRow {
                    label(String(localized: "Now", comment: "kind:label · a suggestion, what’s there before it"))
                    Text(String(localized: "Empty", comment: "kind:label · a suggestion, nothing is there now"))
                        .atlasTextStyle(.body)
                        .foregroundStyle(Palette.label2)
                }
                GridRow {
                    label(String(localized: "Suggested"))
                    SuggestedText(suggestion.value, arrivalKey: suggestion.id, arrivedAt: suggestion.arrivedAt)
                        .atlasTextStyle(.body)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .environment(\.layoutDirection, locale.isRTL ? .rightToLeft : .leftToRight)
                }
            }
            if let details = suggestion.layers?.details { SuggestionDetailsDisclosure(details: details) }
        }
        .padding(Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .suggestionSurface(isSettling: false, arrivalKey: suggestion.id, arrivedAt: suggestion.arrivedAt)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("submit.whatsNew.suggestion")
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .atlasTextStyle(.subheadline)
            .fontWeight(.semibold)
            .foregroundStyle(Palette.label2)
            .fixedSize()
    }
}
