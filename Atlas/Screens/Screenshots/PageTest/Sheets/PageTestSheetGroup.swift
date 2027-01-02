//
//  PageTestSheetGroup.swift
//  Atlas
//

import SwiftUI

/// A named group of lines in a page test sheet: “Changes now”.
struct PageTestSheetGroup<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text(title)
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 0) { content() }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.raised, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .cardOutline()
        }
    }
}
