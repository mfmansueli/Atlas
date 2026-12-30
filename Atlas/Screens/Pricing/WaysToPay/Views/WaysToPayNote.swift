//
//  WaysToPayNote.swift
//  Atlas
//

import SwiftUI

/// A neutral note under a card: what has to happen elsewhere before people
/// see it, with the button that starts it.
struct WaysToPayNote<Action: View>: View {
    let title: String
    let detail: String
    @ViewBuilder var action: () -> Action

    var body: some View {
        HStack(spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(title)
                    .atlasTextStyle(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            action()
                .fixedSize()
        }
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.medium)
        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("waysToPay.note")
    }
}
