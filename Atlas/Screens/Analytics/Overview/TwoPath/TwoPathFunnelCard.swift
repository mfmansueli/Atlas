//
//  TwoPathFunnelCard.swift
//  Atlas
//

import SwiftUI

/// The top card of Analytics → Overview (board 95): the result first
/// ("Search: 1 in 58 impressions became a download"), why in one line
/// with one number, the two paths, the note, and "How these two numbers
/// are made" on demand.
struct TwoPathFunnelCard: View {
    let report: TwoPathReport
    var showsDetails = false

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(report.title)
                    .atlasTextStyle(.title3)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("analytics.twoPath.title")
                Text(report.why)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("analytics.twoPath.why")
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(report.spoken))
            .accessibilityIdentifier("analytics.twoPath.headline")
            TwoPathFunnel(report: report)
                .padding(.vertical, Spacing.xxSmall)
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
                Image(systemName: "info.circle")
                    .foregroundStyle(Palette.label2)
                    .accessibilityHidden(true)
                Text(report.note)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("analytics.twoPath.note")
            TwoPathFactsDisclosure(
                title: String(localized: "How these two numbers are made", comment: "kind:disclosure · Analytics two paths"),
                why: report.detailsWhy,
                facts: report.details,
                identifier: "analytics.twoPath.details",
                isExpanded: showsDetails
            )
        }
        .accessibilityIdentifier("analytics.twoPath")
    }
}
