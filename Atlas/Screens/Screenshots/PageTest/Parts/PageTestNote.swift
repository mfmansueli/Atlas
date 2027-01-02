//
//  PageTestNote.swift
//  Atlas
//

import SwiftUI

/// A neutral note on the page: what happens somewhere else, with the
/// button that goes there.
struct PageTestNote<Action: View>: View {
    let title: String
    let detail: String
    @ViewBuilder var action: () -> Action

    var body: some View {
        WrappingRow(spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(title)
                    .atlasTextStyle(.headline)
                Text(detail)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            .accessibilityElement(children: .combine)
            .growsInRow(minWidth: Metrics.pageTestTextMinWidth)
            action()
        }
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pageTest.note")
    }
}
