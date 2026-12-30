//
//  LanguageBar.swift
//  Atlas
//

import SwiftUI

/// Over an event's texts and a product page's (README-DS §12, one picker,
/// not tabs; the Store Page has the same parts in its version bar): the
/// language picker with how many suggestions wait here, Accept All
/// Languages beside it with the total, ‹ › to the previous or next language with suggestions (⌘[ and
/// ⌘]), how many wait elsewhere, and Accept n in this language. When Accept
/// All doesn't ask first, the line under it says so and offers Ask First.
/// The picker changes the editor and the preview together.
struct LanguageBar<Trailing: View>: View {
    let model: LanguageBarModel
    /// Accept All Languages is part of Pro and the person is on Free.
    var showsProChip = false
    let onSelect: (StoreLocale) -> Void
    let onAcceptAll: () -> Void
    let onAcceptHere: () -> Void
    var onAskFirst: () -> Void = {}
    /// More controls at the end of the bar.
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            FlowLayout(spacing: Spacing.small) {
                LanguagePickerButton(model: model, style: .full, onSelect: onSelect, onAcceptAll: onAcceptAll)
                acceptAll
                LanguageBarArrows(model: model, onSelect: onSelect)
                if !model.restText.isEmpty {
                    Text(model.restText)
                        .font(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .lineLimit(1)
                        .accessibilityIdentifier("languageBar.rest")
                }
                if model.hereCount > 0 {
                    Button(model.acceptHereTitle, action: onAcceptHere)
                        .accessibilityIdentifier("languageBar.acceptHere")
                }
                trailing()
            }
            if model.showsAcceptsRightAway {
                LanguageBarAcceptsRightAwayLine(onAskFirst: onAskFirst)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, Spacing.xSmall)
        .padding(.trailing, 10)
        .padding(.vertical, Spacing.xSmall)
        .background(Palette.raised, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Palette.separator, lineWidth: 0.5)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("languageBar")
    }

    /// Prominent while there's something to accept.
    @ViewBuilder
    private var acceptAll: some View {
        let button = LanguageBarAcceptAllButton(model: model, showsProChip: showsProChip, action: onAcceptAll)
        if model.totalCount > 0 {
            button.buttonStyle(.borderedProminent)
        } else {
            button.buttonStyle(.bordered)
        }
    }
}
