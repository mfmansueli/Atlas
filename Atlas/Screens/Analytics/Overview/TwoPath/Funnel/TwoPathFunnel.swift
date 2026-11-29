//
//  TwoPathFunnel.swift
//  Atlas
//

import SwiftUI

/// TwoPathFunnel (README-DS §18.1, board 95): Impressions → two paths
/// (Opened the page · Got it from search results) → Downloads, with the
/// split bar. Side by side where four boxes fit; stacked under that.
struct TwoPathFunnel: View {
    let report: TwoPathReport

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: Spacing.xxSmall) {
                impressions
                chevron
                paths
                chevron
                downloads
            }
            VStack(alignment: .leading, spacing: Spacing.small) {
                impressions
                paths
                downloads
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(String(localized: "From impression to download, two ways", comment: "kind:accessibility-label · Analytics two paths")))
        .accessibilityIdentifier("analytics.twoPath.funnel")
    }

    private var impressions: some View {
        TwoPathBox(
            label: String(localized: "Impressions", comment: "kind:label · Analytics two paths"),
            value: AnalyticsText.count(report.impressions),
            hint: report.impressionsDetail.isEmpty ? nil : report.impressionsDetail,
            identifier: "analytics.twoPath.impressions"
        )
    }

    private var paths: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            TwoPathBox(
                label: String(localized: "Opened the page", comment: "kind:label · Analytics two paths"),
                value: AnalyticsText.count(report.pageViews),
                suffix: report.pageViewText,
                hint: String(localized: "then downloaded from the page", comment: "kind:hint · Analytics two paths"),
                rule: Palette.analyticsPage,
                identifier: "analytics.twoPath.page"
            )
            TwoPathBox(
                label: String(localized: "Got it from search results", comment: "kind:label · Analytics two paths"),
                value: AnalyticsText.count(report.straight),
                suffix: String(localized: "downloads", comment: "kind:label · Analytics two paths, after a count"),
                hint: String(localized: "never opened the page", comment: "kind:hint · Analytics two paths"),
                rule: Palette.analyticsSearch,
                identifier: "analytics.twoPath.straight"
            )
        }
    }

    private var downloads: some View {
        TwoPathBox(
            label: String(localized: "Downloads", comment: "kind:label · Analytics two paths"),
            value: AnalyticsText.count(report.downloads),
            hint: report.downloadsDetail,
            identifier: "analytics.twoPath.downloads"
        ) {
            TwoPathSplitBar(pageShare: report.pageShare)
                .padding(.top, Spacing.xxSmall)
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .imageScale(.small)
            .foregroundStyle(Palette.label3)
            .frame(width: Spacing.medium)
            .accessibilityHidden(true)
    }
}
