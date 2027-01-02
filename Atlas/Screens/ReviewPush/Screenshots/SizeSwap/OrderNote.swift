//
//  OrderNote.swift
//  Atlas
//

import SwiftUI

/// What goes first in a push and what waits for it: a neutral note under the
/// rows it's about (README-DS §33).
struct OrderNote: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .atlasTextStyle(.headline)
            Text(detail)
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("review.shots.orderNote")
    }
}
