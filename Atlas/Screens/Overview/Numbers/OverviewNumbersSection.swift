//
//  OverviewNumbersSection.swift
//  Atlas
//

import SwiftUI

/// "How Alba is doing": three numbers, and what Atlas is still checking.
struct OverviewNumbersSection: View {
    let appName: String
    let period: String
    let tiles: [OverviewNumberTileContent]
    /// "Atlas is still checking how the new screenshots did."
    let watchLine: String?
    let isNarrow: Bool
    let onOpen: (AnalyticsTab) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            OverviewSectionTitle(
                title: String(localized: "How \(appName) is doing", comment: "kind:section-title · Overview, the three numbers"), detail: period, id: "numbers"
            )
            EqualHeightRow(spacing: Spacing.medium) {
                ForEach(tiles) { tile in
                    OverviewNumberTile(content: tile, isNarrow: isNarrow) { onOpen(tile.tab) }
                }
            }
            if let watchLine { watch(watchLine) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("overview.numbers")
    }

    private func watch(_ line: String) -> some View {
        FlowLayout(spacing: Spacing.xSmall) {
            Label {
                Text(line)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "clock")
            }
            .foregroundStyle(Palette.label2)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("overview.watch")
            Button(String(localized: "Show", comment: "kind:button · Overview, opens the change that’s being measured")) { onOpen(.afterChanges) }
                .plainButton()
                .accessibilityIdentifier("overview.watch.show")
        }
        .atlasTextStyle(.callout)
    }
}
