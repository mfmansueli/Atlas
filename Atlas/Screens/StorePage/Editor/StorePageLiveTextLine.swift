//
//  StorePageLiveTextLine.swift
//  Atlas
//

import SwiftUI

/// Under a text that's different from the App Store's (README-DS §20): "On
/// the App Store:" with the first lines of what people see now, and Undo to
/// put it back.
struct StorePageLiveTextLine: View {
    /// "On the App Store:", or "In 1.3:" for What's New.
    let label: String
    let text: String
    var isRightToLeft = false
    let actionTitle: String
    /// "Subtitle": VoiceOver tells one Undo from another by it.
    let fieldTitle: String
    /// The field's, for the line's identifiers.
    let identifier: String
    let action: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
            Text(label)
                .fontWeight(.semibold)
                .foregroundStyle(Palette.label2)
                .fixedSize()
            Group {
                if text.isEmpty {
                    Text("Not filled in", comment: "kind:status · Store Page, a text to read that’s empty")
                } else {
                    Text(verbatim: text)
                }
            }
            .foregroundStyle(Palette.label2)
            .lineLimit(2)
            .truncationMode(.tail)
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, isRightToLeft ? .rightToLeft : .leftToRight)
            .help(Text(verbatim: text))
            .accessibilityIdentifier("storePage.liveText.\(identifier).value")
            Button(action: action) {
                Text(actionTitle)
                    .fontWeight(.semibold)
            }
            .plainButton()
            .fixedSize()
            .accessibilityLabel(Text(verbatim: "\(actionTitle), \(fieldTitle)"))
            .accessibilityIdentifier("storePage.liveText.\(identifier).undo")
        }
        .atlasTextStyle(.callout)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storePage.liveText.\(identifier)")
    }
}

#Preview {
    StorePageLiveTextLine(
        label: "On the App Store:", text: "Diary, mood & memories", actionTitle: "Undo", fieldTitle: "Subtitle", identifier: "subtitle"
    ) {}
        .padding()
        .frame(width: 520)
}
