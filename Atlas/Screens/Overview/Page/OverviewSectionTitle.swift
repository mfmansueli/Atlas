//
//  OverviewSectionTitle.swift
//  Atlas
//

import SwiftUI

/// A section's title on the Overview, with a quiet line after it: the
/// numbers' period, or what the list is for. The line goes under the title
/// when there's no room beside it.
struct OverviewSectionTitle: View {
    let title: String
    var detail: String?
    /// The identifiers' middle: "numbers", "later".
    let id: String

    var body: some View {
        FlowLayout(alignment: .firstTextBaseline, spacing: Spacing.small, lineSpacing: Spacing.tiny) {
            Text(title)
                .atlasTextStyle(.title3)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("overview.\(id).title")
            if let detail {
                Text(detail)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("overview.\(id).detail")
            }
        }
        .padding(.top, Spacing.small)
        .padding(.horizontal, Spacing.tiny)
    }
}
