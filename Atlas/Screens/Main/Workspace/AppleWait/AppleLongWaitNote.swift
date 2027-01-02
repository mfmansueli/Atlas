//
//  AppleLongWaitNote.swift
//  Atlas
//

import SwiftUI

/// "Paused until 15:10" over a page that has content, when the key used up
/// its hour (README-DS §35): a neutral note, never amber or red, with one
/// Plain button.
struct AppleLongWaitNote: View {
    let text: AppleWaitText
    let onWhy: () -> Void

    var body: some View {
        HStack(spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(text.title)
                    .atlasTextStyle(.headline)
                Text(text.message)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            // Not `fixedSize`: at the least width AppKit measures, the words
            // would go one under the other and make the window taller.
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(text.spoken(loading: nil)))
            Button(String(localized: "Why This Happens", comment: "kind:button · Plain, a section waits for Apple"), action: onWhy)
                .plainButton()
                .fixedSize()
                .accessibilityIdentifier("appleWait.why")
        }
        .padding(Spacing.medium)
        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("appleWait.note")
    }
}
