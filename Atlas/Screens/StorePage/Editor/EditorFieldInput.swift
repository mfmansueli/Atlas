//
//  EditorFieldInput.swift
//  Atlas
//

import SwiftUI

/// The edited locale's text for one field: a text field (two lines for
/// Promotional Text, which rarely fits in one), or a text area for
/// Description and What's New. Right-to-left locales lay it out from the
/// right; URLs always stay left to right. Over the limit or an invalid URL
/// draws a red outline. "Use and Edit" on a suggestion focuses it.
struct EditorFieldInput: View {
    let field: ListingField
    let locale: StoreLocale
    @Binding var text: String
    let isEditable: Bool
    let isBlocked: Bool
    var isFocusRequested = false
    var onFocus: () -> Void = {}

    @FocusState private var isFocused: Bool

    var body: some View {
        Group {
            if field.isMultiline {
                TextEditor(text: $text)
                    .font(.callout)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, Spacing.xxSmall)
                    .padding(.vertical, Spacing.xxSmall)
                    .frame(height: field == .description ? 130 : 90)
                    .focused($isFocused)
                    .tabMovesFocus()
                    .background(Palette.content, in: shape)
                    .overlay(shape.strokeBorder(isBlocked ? Palette.err : Palette.separator2, lineWidth: isBlocked ? 1.5 : 1))
            } else {
                TextField(text: $text, prompt: Text(field.isURL ? "https://" : ""), axis: field == .promotionalText ? .vertical : .horizontal) {
                    Text(field.title)
                }
                .lineLimit(field == .promotionalText ? 2...4 : 1...1)
                .textFieldStyle(.roundedBorder)
                .font(.callout)
                .focused($isFocused)
                .overlay {
                    if isBlocked {
                        shape.strokeBorder(Palette.err, lineWidth: 1.5)
                    }
                }
            }
        }
        .disabled(!isEditable)
        .environment(\.layoutDirection, isRightToLeft ? .rightToLeft : .leftToRight)
        .accessibilityLabel(Text("\(locale.name), \(field.title)"))
        .accessibilityIdentifier("storePage.input.\(field.rawValue)")
        .task(id: isFocusRequested) {
            guard isFocusRequested else { return }
            await Task.yield()
            isFocused = true
            onFocus()
        }
    }

    private var isRightToLeft: Bool { locale.isRTL && !field.isURL }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.field, style: .continuous)
    }
}
