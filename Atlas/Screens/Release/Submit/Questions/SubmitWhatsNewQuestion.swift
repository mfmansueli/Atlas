//
//  SubmitWhatsNewQuestion.swift
//  Atlas
//

import SwiftUI

/// A language without What's New: what an assistant suggested, or a field
/// to write it, and the primary language's text to compare.
struct SubmitWhatsNewQuestion: View {
    @Bindable var model: SubmitSheetModel
    let locale: StoreLocale

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            switch model.whatsNew(locale)?.state {
            case let .suggested(suggestion): SubmitSuggestedText(suggestion: suggestion, locale: locale)
            case .missing, nil: field
            case .written, .notPushed: text(model.whatsNew(locale)?.text ?? "", title: locale.name)
            }
            if let primary, !primary.text.isEmpty {
                text(primary.text, title: String(localized: "In \(primary.locale.name)", comment: "kind:label · Submit sheet, What’s New in the primary language"))
            }
        }
    }

    /// The primary language's, when it's another one.
    private var primary: WhatsNewRow? {
        model.release.whatsNewRows.first.flatMap { $0.locale == locale ? nil : $0 }
    }

    private var field: some View {
        let written = Binding { model.writtenTexts[locale] ?? "" } set: { model.writtenTexts[locale] = $0 }
        let limit = ListingField.whatsNew.limit
        return VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            TextEditor(text: written)
                .atlasTextStyle(.body)
                .scrollContentBackground(.hidden)
                .padding(Spacing.small)
                .frame(height: Metrics.submitTextHeight)
                .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
                .environment(\.layoutDirection, locale.isRTL ? .rightToLeft : .leftToRight)
                .accessibilityLabel(Text(String(localized: "What’s New in \(locale.name)", comment: "kind:sheet-title · Submit sheet, a language without it")))
                .accessibilityIdentifier("submit.whatsNew.field")
            if let limit {
                Text("\(limit.count(written.wrappedValue)) / \(limit.maximum)")
                    .atlasTextStyle(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(limit.isExceeded(by: written.wrappedValue) ? Palette.warn : Palette.label2)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private func text(_ text: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            Text(title)
                .atlasTextStyle(.headline)
            Text(text)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .textSelection(.enabled)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.medium)
        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
