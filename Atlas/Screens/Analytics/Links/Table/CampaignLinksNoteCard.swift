//
//  CampaignLinksNoteCard.swift
//  Atlas
//

import SwiftUI

/// The grey card under the links: which have no number yet, and when Apple
/// shows one.
struct CampaignLinksNoteCard: View {
    let note: CampaignLinksNote

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            Text(note.title)
                .atlasTextStyle(.headline)
            Text(note.text)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .lineLimit(3)
        }
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("analytics.links.note")
    }
}
