//
//  MonthlyPriceTable.swift
//  Atlas
//

import SwiftUI

/// Each country's price all at once, each month and after 12 months. While
/// it's edited, each month is a field: a price typed there is that country's
/// alone. A few big App Stores show first, then every country.
struct MonthlyPriceTable: View {
    let ways: WaysToPay
    /// Countries it's offered in.
    let territoryIDs: Set<String>
    /// The month's price, while it's edited.
    var editor: MonthlyPlanEditor?

    @State private var showsAll = false

    var body: some View {
        let rows = shown
        VStack(spacing: 0) {
            WaysToPayTableHeader(titles: columns)
            LazyVStack(spacing: 0) {
                ForEach(rows, id: \.self) { id in
                    row(id, isLast: id == rows.last)
                }
            }
            if !showsAll, territoryIDs.count > Self.fewest {
                Divider()
                HStack {
                    Button {
                        showsAll = true
                    } label: {
                        Text("Show All \(territoryIDs.count) Countries", comment: "kind:button")
                    }
                    .plainButton()
                    .accessibilityIdentifier("waysToPay.monthly.showAll")
                    Spacer(minLength: 0)
                }
                .frame(minHeight: Metrics.payTableRowHeight)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Monthly price by country", comment: "kind:accessibility-label"))
    }

    /// Countries before Show All.
    private static let fewest = 4

    /// The first few, then those Apple leaves out, which are sold there all
    /// at once.
    private var shown: [String] {
        let offered = WaysToPayText.ordered(territoryIDs)
        let left = MonthlyPlanRule.notOffered.filter { ways.prices[$0] != nil }.sorted { $0 > $1 }
        return showsAll ? offered + left : Array(offered.prefix(Self.fewest)) + left.prefix(1)
    }

    private var columns: [String] {
        [
            String(localized: "Country or region", comment: "kind:column"),
            String(localized: "All at once", comment: "kind:column"),
            String(localized: "Each month", comment: "kind:column"),
            String(localized: "After 12 months", comment: "kind:column"),
        ]
    }

    @ViewBuilder
    private func row(_ id: String, isLast: Bool) -> some View {
        let currency = WaysToPayText.currency(id)
        let once = ways.prices[id].map { currency.format($0.price) } ?? "—"
        if MonthlyPlanRule.notOffered.contains(id) {
            WaysToPayTableRow(
                columns: columns, values: [WaysToPayText.place(id), once, String(localized: "Not offered", comment: "kind:label"), "—"],
                isDimmed: true, isLast: isLast
            )
        } else if let editor {
            fieldRow(id, editor: editor, once: once, currency: currency, isLast: isLast)
        } else {
            let price = ways.monthly.value?.prices[id]?.price
            WaysToPayTableRow(
                columns: columns,
                values: [
                    WaysToPayText.place(id), once, price.map(currency.format) ?? "—",
                    price.map { currency.format(MonthlyPlanRule.total($0)) } ?? "—",
                ],
                isLast: isLast
            )
        }
    }

    private func fieldRow(_ id: String, editor: MonthlyPlanEditor, once: String, currency: CurrencyFormat, isLast: Bool) -> some View {
        let price = id == editor.territoryID ? editor.price : editor.byHand[id] ?? editor.point(in: id)?.price
        let place = WaysToPayText.place(id)
        return VStack(spacing: 0) {
            HStack(spacing: Spacing.medium) {
                Text(place)
                    .fontWeight(.semibold)
                    .waysToPayCell(isFirst: true)
                Text(once)
                    .monospacedDigit()
                    .waysToPayCell()
                    .accessibilityLabel(Text("All at once in \(place): \(once)", comment: "kind:accessibility-label"))
                Group {
                    if price == nil, editor.isFilling || editor.isLoading {
                        SkeletonBlock(width: Metrics.payTableFieldWidth, height: Metrics.payFieldHeight, cornerRadius: Radius.field)
                    } else {
                        WaysToPayPriceField(
                            label: String(localized: "Each month, in \(place)", comment: "kind:field-label"), price: price, currency: currency,
                            isWrong: price.map { !editor.fits($0, in: id) } ?? false
                        ) { editor.setPrice($0, in: id) } onSettle: {
                            Task { await editor.settlePrice(in: id) }
                        }
                        .accessibilityIdentifier("waysToPay.monthly.price.\(id)")
                    }
                }
                .waysToPayCell()
                Text(price.map { currency.format(MonthlyPlanRule.total($0)) } ?? "—")
                    .monospacedDigit()
                    .waysToPayCell()
                    .accessibilityLabel(Text("After 12 months in \(place): \(price.map { currency.format(MonthlyPlanRule.total($0)) } ?? "—")", comment: "kind:accessibility-label"))
            }
            .atlasTextStyle(.callout)
            .lineLimit(1)
            .frame(minHeight: Metrics.payFieldRowHeight)
            if !isLast { Divider() }
        }
        .accessibilityElement(children: .contain)
    }
}
