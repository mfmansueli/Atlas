//
//  PromotedStoreRow.swift
//  Atlas
//

import SwiftUI

/// A line of the App Store preview: the picture, a name over a line, and
/// the App Store's button, which does nothing here.
struct PromotedStoreRow<Picture: View>: View {
    let title: String
    let detail: String?
    /// "Get", or the price; nil while it isn't known.
    let button: String?
    @ViewBuilder let picture: () -> Picture

    var body: some View {
        HStack(spacing: Spacing.small) {
            picture()
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .atlasTextStyle(.headline)
                    .lineLimit(1)
                if let detail {
                    Text(detail)
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let button {
                Text(button)
                    .atlasTextStyle(.headline)
                    .foregroundStyle(Palette.accentText)
                    .padding(.horizontal, Spacing.medium)
                    .padding(.vertical, Spacing.xxSmall)
                    .background(Palette.fill2, in: Capsule())
                    .fixedSize()
            }
        }
        .accessibilityElement(children: .combine)
    }
}
