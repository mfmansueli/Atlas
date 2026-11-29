//
//  TwoPathBox.swift
//  Atlas
//

import SwiftUI

/// One box of the two-path funnel (README-DS §18.1): its label, the
/// number in Title 1 (tabular) with an optional share beside it, a hint
/// under it, on fill-1; a path's box has a 3 pt rule in its series colour
/// on the left.
struct TwoPathBox<Footer: View>: View {
    let label: String
    let value: String
    var suffix: String?
    var hint: String?
    /// analytics.page or analytics.search for a path; nil for Impressions
    /// and Downloads.
    var rule: Color?
    var identifier: String
    @ViewBuilder var footer: () -> Footer

    var body: some View {
        HStack(spacing: 0) {
            if let rule {
                Rectangle()
                    .fill(rule)
                    .frame(width: Metrics.twoPathRule)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(label)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(2)
                HStack(alignment: .firstTextBaseline, spacing: Spacing.xxSmall) {
                    Text(value)
                        .atlasTextStyle(.title1)
                        .monospacedDigit()
                        .lineLimit(1)
                    if let suffix {
                        Text(suffix)
                            .atlasTextStyle(.callout)
                            .monospacedDigit()
                            .foregroundStyle(Palette.label2)
                            .lineLimit(1)
                    }
                }
                if let hint {
                    Text(hint)
                        .atlasTextStyle(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                footer()
            }
            .padding(Spacing.small)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minWidth: Metrics.twoPathBoxMinWidth, maxWidth: .infinity, alignment: .leading)
        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(identifier)
    }
}

extension TwoPathBox where Footer == EmptyView {
    init(label: String, value: String, suffix: String? = nil, hint: String? = nil, rule: Color? = nil, identifier: String) {
        self.init(label: label, value: value, suffix: suffix, hint: hint, rule: rule, identifier: identifier) { EmptyView() }
    }
}
