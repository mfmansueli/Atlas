//
//  BreakdownTableView.swift
//  Atlas
//

import SwiftUI

/// The breakdown as a ranked table: a sortable header, the totals row
/// ("All territories"), one row per territory, language, source, device or
/// page, and the footer with what the numbers leave out and what the marks
/// mean.
struct BreakdownTableView: View {
    @Bindable var viewModel: AnalyticsViewModel
    let table: BreakdownTable
    let layout: BreakdownColumnLayout

    /// Nil in previews without the main window.
    @Environment(WorkspaceNavigator.self) private var navigator: WorkspaceNavigator?

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            totals
            Divider()
            ScrollView {
                if viewModel.sortedRows.isEmpty {
                    Text(table.dimension.emptyText)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Spacing.medium)
                        .accessibilityIdentifier("analytics.breakdown.empty")
                }
                LazyVStack(spacing: 0) {
                    ForEach(viewModel.sortedRows) { row in
                        BreakdownRowView(
                            row: row, layout: layout, table: table, isSelected: viewModel.selectedRowID == row.id,
                            onOpenPage: openPage(row)
                        ) {
                            viewModel.toggleRow(row.id)
                        }
                        Divider()
                    }
                    // An identity of its own: with the territory's, the lazy
                    // stack keeps drawing the row it was before.
                    ForEach(table.leftOut, id: \.leftOutID) { row in
                        BreakdownLeftOutRowView(row: row, layout: layout) { viewModel.includeAgain(row.id) }
                        Divider()
                    }
                }
            }
            Divider()
            footer
        }
        .background(Palette.raised, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Palette.separator, lineWidth: 0.5) }
        .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("analytics.breakdown.table")
    }

    /// A custom product page's row opens the page in Custom Product Pages.
    private func openPage(_ row: BreakdownRow) -> (() -> Void)? {
        guard table.dimension == .productPage, row.name != ProductPageNumbers.defaultPageName, let navigator else { return nil }
        let appID = viewModel.app.id
        return { navigator.open(.productPages, intent: .showProductPage(name: row.name), appID: appID) }
    }

    /// Apple's gaps and splits, then the legend (board 92: in the
    /// table's footer, not above it).
    private var footer: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text(table.footer)
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                // Not fixedSize: outside a scroll view that's measured near
                // zero wide and grows the window's minimum height.
                .lineLimit(4)
                .accessibilityIdentifier("analytics.breakdown.footer")
            BreakdownLegend(appName: viewModel.dataset.appName)
        }
        .frame(minWidth: Metrics.breakdownFooterMinWidth, maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
    }

    private var header: some View {
        HStack(spacing: 0) {
            headerButton(.name, title: table.dimension.columnTitle)
                .frame(minWidth: BreakdownColumnLayout.nameMinimum, maxWidth: .infinity, alignment: .leading)
            ForEach(layout.columns) { column in
                headerButton(column, title: column.title)
                    .frame(width: layout.width(of: column), alignment: .trailing)
                    .frame(maxHeight: .infinity)
                    .background(layout.isHighlighted(column) ? Palette.accentTint : Color.clear)
            }
        }
        .padding(.horizontal, Spacing.medium)
        .frame(height: Metrics.tableHeaderHeight)
        .background(Palette.fill1)
        // VoiceOver reads the headers before the rows.
        .accessibilityElement(children: .contain)
        .accessibilitySortPriority(1)
    }

    private func headerButton(_ column: BreakdownColumn, title: String) -> some View {
        let isSorted = viewModel.sortColumn == column
        let ascending = viewModel.sortAscending
        let hint = [column.explanation, BreakdownSortLabel.hint(title: title, isSorted: isSorted, ascending: ascending)]
            .compactMap(\.self).joined(separator: "\n")
        return Button {
            viewModel.sort(by: column)
        } label: {
            HStack(spacing: 2) {
                Text(title)
                if isSorted {
                    Image(systemName: BreakdownSortLabel.systemImage(ascending: ascending)).imageScale(.small)
                }
            }
            .atlasTextStyle(.subheadline)
            .fontWeight(isSorted ? .semibold : .medium)
            .foregroundStyle(isSorted ? Palette.label : Palette.label2)
            .lineLimit(1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(Text(hint))
        .accessibilityLabel(Text(BreakdownSortLabel.label(title: title, isSorted: isSorted, ascending: ascending)))
        .accessibilityHint(Text(hint))
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("analytics.breakdown.sort.\(column.rawValue)")
    }

    private var totals: some View {
        HStack(spacing: 0) {
            Text(totalsTitle)
                .atlasTextStyle(.callout)
                .fontWeight(.semibold)
                .lineLimit(2)
                .frame(minWidth: BreakdownColumnLayout.nameMinimum, maxWidth: .infinity, alignment: .leading)
            ForEach(layout.columns) { column in
                Text(Self.text(column, totals: table.totals, subscribers: table.subscribers, after: table.afterDownload))
                    .atlasTextStyle(.callout)
                    .fontWeight(.medium)
                    .monospacedDigit()
                    .lineLimit(1)
                    .frame(width: layout.width(of: column), alignment: .trailing)
                    .frame(maxHeight: .infinity)
                    .background(layout.isHighlighted(column) ? Palette.accentTint : Color.clear)
            }
        }
        // Two lines at most: fixedSize outside a scroll view is measured
        // near zero wide, and more would grow the window's minimum height.
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, Spacing.medium)
        .frame(minHeight: Metrics.tableHeaderHeight)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("analytics.breakdown.totals")
    }

    /// "Total without Italy" once a territory is left out (board 96).
    private var totalsTitle: String {
        guard !table.leftOut.isEmpty else { return table.dimension.totalsTitle }
        let names = table.leftOut.map(\.name).formatted(.list(type: .and))
        return String(localized: "Total without \(names)", comment: "kind:label · Analytics Break It Down totals")
    }

    /// A cell's text, the funnel's or the newer reports'.
    static func text(_ column: BreakdownColumn, totals: FunnelTotals, subscribers: SubscriberCounts?, after: AfterDownloadNumbers?) -> String {
        switch column {
        case .trials: subscribers.map { AnalyticsText.count($0.trials) } ?? "—"
        case .paid: subscribers.map { AnalyticsText.count($0.paid) } ?? "—"
        case .trialToPaid: subscribers?.trialToPaidFraction.map(AnalyticsText.percent) ?? "—"
        case .deleted30: after?.deletedWithin30.fraction.map(AnalyticsText.percent) ?? "—"
        case .sessionsPerActiveDay: after?.sessionsPerActiveDay.map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "—"
        default: totalText(column, totals)
        }
    }

    static func totalText(_ column: BreakdownColumn, _ totals: FunnelTotals) -> String {
        switch column {
        case .name: ""
        case .impressions: totals.impressions.map(AnalyticsText.count) ?? "—"
        case .pageViews: totals.pageViews.map(AnalyticsText.count) ?? "—"
        case .viewRate: totals.fraction(.pageViews).map(AnalyticsText.percent) ?? "—"
        case .downloads: totals.downloads.map(AnalyticsText.count) ?? "—"
        case .downloadRate: totals.fraction(.downloads).map(AnalyticsText.percent) ?? "—"
        case .starts: totals.starts.map(AnalyticsText.count) ?? "—"
        case .startRate: totals.startFraction.map(AnalyticsText.percent) ?? "—"
        case .proceeds: totals.proceeds.map(AnalyticsText.dollars) ?? "—"
        case .trials, .paid, .trialToPaid, .deleted30, .sessionsPerActiveDay: "—"
        }
    }
}
