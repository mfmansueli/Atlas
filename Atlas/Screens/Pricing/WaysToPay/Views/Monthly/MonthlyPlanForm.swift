//
//  MonthlyPlanForm.swift
//  Atlas
//

import SwiftUI

/// Setting up or changing "Pay monthly, stay 12 months": the price in one
/// country with Apple's range, what it makes everywhere else, and where the
/// change goes.
struct MonthlyPlanForm: View {
    @Bindable var viewModel: PricingViewModel
    @Bindable var editor: MonthlyPlanEditor

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            if !editor.isNew {
                WaysToPayStartsRow(way: .monthly, startDay: $editor.startDay, today: viewModel.today())
                stopRow
            }
            price
            if let failure = editor.failure {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                    ErrorCopyMessage(copy: failure)
                    Button(String(localized: "Try Again", comment: "kind:button")) { Task { await editor.retry() } }
                        .secondaryButton()
                        .accessibilityIdentifier("waysToPay.monthly.tryAgain")
                }
            }
            MonthlyPriceTable(ways: editor.ways, territoryIDs: editor.chosen, editor: editor)
            Text(
                "The 12 payments must add up to at least the yearly price, and at most \(MonthlyPlanRule.highestText) times it. That’s Apple’s rule.",
                comment: "kind:hint"
            )
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
            WaysToPayFormFooter(
                way: .monthly,
                problem: editor.problem,
                stop: viewModel.waysToPay.stops[.monthly] ?? viewModel.waysToPayStop(productID: editor.product.id),
                text: footer,
                isWorking: editor.isFilling,
                canAdd: editor.canAdd,
                onCancel: { viewModel.waysToPay.close(.monthly) },
                onAdd: { Task { await viewModel.addWay(.monthly, product: editor.product) } },
                extra: { EmptyView() }
            )
        }
    }

    private var stopRow: some View {
        WaysToPaySettingRow(
            title: String(localized: "Stop offering it", comment: "kind:field-label"),
            detail: String(localized: "New people can’t choose it. People already paying monthly finish their 12 months.", comment: "kind:hint")
        ) {
            Button(String(localized: "Stop Offering…", comment: "kind:button")) { viewModel.waysToPay.confirmation = .stopMonthly }
                .destructiveButton()
                .accessibilityIdentifier("waysToPay.monthly.stopOffering")
        }
    }

    private var price: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                Text(label)
                    .atlasTextStyle(.headline)
                Text("Apple fills in the other countries from it", comment: "kind:hint")
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
            .accessibilityElement(children: .combine)
            WaysToPayPriceField(
                label: label, price: editor.price, currency: editor.currency, width: Metrics.payPriceFieldWidth, alignment: .leading,
                isWrong: editor.price.map { !editor.fits($0, in: editor.territoryID) } ?? false,
                onChange: { editor.setPrice($0) }, onSettle: editor.settlePrice
            )
            .disabled(editor.isLoading)
            .accessibilityIdentifier("waysToPay.monthly.price")
            if editor.isLoading {
                SkeletonLine(height: Metrics.payRangeTrack)
                    .frame(height: Metrics.payRangeHeight)
            } else if !editor.points.isEmpty {
                MonthlyPriceRange(points: editor.points, price: editor.price, currency: editor.currency) { editor.setPrice($0) }
            }
        }
    }

    private var label: String {
        String(localized: "Each month, in \(WaysToPayText.sentencePlace(editor.territoryID))", comment: "kind:field-label")
    }

    private var footer: String {
        let countries = WaysToPayText.countries(editor.chosen.count)
        guard !editor.isNew else {
            return String(
                localized: "\(countries). People already on \(editor.product.name) keep what they have.",
                comment: "kind:hint · the first value reads “173 countries”"
            )
        }
        guard editor.hasChanges else { return String(localized: "Nothing changed yet.", comment: "kind:hint") }
        let gone = editor.plan.territoryIDs.subtracting(editor.chosen).count
        if gone > 0 {
            return String(
                localized: "New people can’t choose it in \(WaysToPayText.countries(gone)) anymore. The others finish their 12 months.",
                comment: "kind:hint · the value reads “12 countries”"
            )
        }
        if let day = editor.startDay {
            return String(localized: "Until \(WaysToPayText.day(day)), today’s prices stay.", comment: "kind:hint")
        }
        return String(localized: "\(countries). People already paying keep their price where it goes up.", comment: "kind:hint · the first value reads “173 countries”")
    }
}
