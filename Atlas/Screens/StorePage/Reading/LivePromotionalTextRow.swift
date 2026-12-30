//
//  LivePromotionalTextRow.swift
//  Atlas
//

import SwiftUI

/// Promotional Text on the App Store tab, the one text Apple lets change
/// without a new version. Edit Now opens the field in place, with the text
/// people see under it; Undo puts that one back and closes it.
struct LivePromotionalTextRow: View {
    let viewModel: StorePageViewModel
    /// The text people see now.
    let text: StorePageReadText

    /// Edit Now was clicked; a change that waits keeps it open.
    @State private var isOpen = false

    var body: some View {
        if isOpen || isPending {
            editor
        } else {
            StorePageReadRow(text: text) {
                Button(action: open) {
                    Text("Edit Now", comment: "kind:button · Store Page, Promotional Text of the version people see")
                        .fontWeight(.semibold)
                }
                .plainButton()
                .atlasTextStyle(.callout)
                .accessibilityLabel(Text("Edit Promotional Text now", comment: "kind:button · Store Page, what VoiceOver says for Edit Now"))
                .accessibilityIdentifier("storePage.editPromotionalText")
            }
        }
    }

    private var field: ListingField { text.field }
    private var language: StoreLocale { text.language }
    private var isPending: Bool { viewModel.draft(field, in: language).isPending }

    private var editor: some View {
        VStack(alignment: .leading, spacing: Metrics.readTextSpacing) {
            WrappingRow(lineSpacing: Spacing.tiny) {
                Text(field.title)
                    .atlasTextStyle(.headline)
                HStack(spacing: Spacing.small) {
                    Text("Goes live without a new version", comment: "kind:caption · Store Page, beside Promotional Text while it’s edited")
                        .atlasTextStyle(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(Palette.ok)
                        .fixedSize(horizontal: false, vertical: true)
                    EditorFieldCounter(field: field, value: viewModel.value(field, in: language))
                }
                .growsInRow(alignment: .trailing)
            }
            EditorFieldInput(
                field: field, locale: language, text: binding, isEditable: true, isBlocked: validation.isBlocking,
                isFocusRequested: viewModel.focusRequest == ListingFieldKey(language, field)
            ) {
                viewModel.focusRequest = nil
            }
            EditorFieldProblems(viewModel: viewModel, field: field, locale: language)
            StorePageLiveTextLine(
                label: String(localized: "On the App Store:", comment: "kind:caption · Store Page, before the text people see now"),
                text: text.text, isRightToLeft: text.isRightToLeft,
                actionTitle: isPending
                    ? String(localized: "Undo", comment: "kind:button")
                    : String(localized: "Cancel", comment: "kind:button"),
                fieldTitle: field.title, identifier: field.rawValue, action: close
            )
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storePage.field.\(field.rawValue)")
    }

    private var validation: ListingFieldValidation { viewModel.validation(of: field, in: language) }

    private var binding: Binding<String> {
        Binding {
            viewModel.value(field, in: language)
        } set: { value in
            viewModel.edit(field, in: language, to: value)
        }
    }

    private func open() {
        isOpen = true
        viewModel.focusRequest = ListingFieldKey(language, field)
    }

    private func close() {
        viewModel.undoChange(field, in: language)
        isOpen = false
    }
}
