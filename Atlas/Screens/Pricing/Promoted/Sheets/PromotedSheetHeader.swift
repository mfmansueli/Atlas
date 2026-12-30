//
//  PromotedSheetHeader.swift
//  Atlas
//

import SwiftUI

/// The top of the Promoted page's sheets: a title and a line.
struct PromotedSheetHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(title)
                .atlasTextStyle(.title2)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("pricing.promoted.sheet.title")
            Text(subtitle)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
