//
//  CampaignLinksCard.swift
//  Atlas
//

import SwiftUI

/// "Your links": every link with its first downloads, the most first. What
/// counts is written once, under the title.
struct CampaignLinksCard: View {
    let report: CampaignLinksReport
    let onCopy: (CampaignLinkRow) -> Void
    let onRemove: (CampaignLinkRow) -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text("Your links", comment: "kind:title · Analytics, Links")
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                Text("First downloads within a day of tapping the link.", comment: "kind:description · Analytics, Links: what the numbers count")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(2)
                if let text = report.insteadText {
                    Text(text)
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .lineLimit(2)
                        .accessibilityIdentifier("analytics.links.month")
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                header
                ForEach(report.rows) { row in
                    Divider()
                    CampaignLinkRowView(row: row) { onCopy(row) } onRemove: { onRemove(row) }
                }
            }
        }
        .accessibilityIdentifier("analytics.links.table")
    }

    private var header: some View {
        CampaignLinkColumns {
            Text("Link", comment: "kind:column · Analytics, Links")
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("Opens", comment: "kind:column · Analytics, Links: the page a link opens")
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("Downloads", comment: "kind:column · Analytics, Links")
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .trailing)
            Color.clear
                .frame(height: 0)
        }
        .atlasTextStyle(.subheadline)
        .fontWeight(.semibold)
        .foregroundStyle(Palette.label2)
        .padding(.vertical, Spacing.xSmall)
        // Each row says its own column names.
        .accessibilityHidden(true)
    }
}
