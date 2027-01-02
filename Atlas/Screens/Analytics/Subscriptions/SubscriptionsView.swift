//
//  SubscriptionsView.swift
//  Atlas
//

import SwiftUI

/// Subscriptions: active subscribers, trial → paid, renewals, why people
/// cancel, per subscription and per territory. Kept to what leads to an
/// action in Pricing, the paywall or Retention.
struct SubscriptionsView: View {
    let report: SubscriptionsReport
    let appName: String
    /// Live retention messages; nil when not read.
    let liveRetentionMessages: Int?
    var retention: RetentionReport?
    var lifecycle: LifecycleReport?
    var gracePeriod: GracePeriodSetting?
    /// Apple's subscription rows name product pages: Break It Down can split them.
    var hasPageRows = false
    var onShow: (SubscriptionsPane) -> Void = { _ in }
    var onBreakDown: () -> Void = {}
    let onAct: (FindingAction, String) -> Void

    private static let renewalWidths: [CGFloat] = [90, 110]
    private static let productWidths: [CGFloat] = [70, 110, 80]
    private static let territoryWidths: [CGFloat] = [80, 110]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                notices
                AdaptiveGridLayout(minimumWidth: 180, spacing: Spacing.medium) {
                    card(String(localized: "Active subscribers"), report.active.map(AnalyticsText.count) ?? "—", report.activeChange.map { String(localized: "\($0) vs a period earlier") } ?? "")
                    Card(padding: Spacing.medium) {
                        title(String(localized: "Trial → paid"))
                        RateLabel(rate: report.trialToPaid, font: .title3.weight(.semibold))
                        Text(report.trialToPaidComparison.map { "\($0.pointsText) \($0.outcome.title)" } ?? String(localized: "Of trials that ended in the period"))
                            .font(.subheadline).foregroundStyle(Palette.label2).monospacedDigit()
                    }
                    card(
                        String(localized: "Proceeds, \(report.period.length) days"), AnalyticsText.dollars(report.proceeds),
                        [report.proceedsChange, String(localized: "after Apple’s commission and taxes")].compactMap(\.self).joined(separator: " · ")
                    )
                    card(
                        String(localized: "Refunds"), AnalyticsText.count(report.refunds),
                        report.charges > 0 ? String(localized: "\(AnalyticsText.percent(Double(report.refunds) / Double(report.charges))) of \(AnalyticsText.count(report.charges)) charges") : ""
                    )
                }
                if let retention, !retention.isEmpty {
                    RetentionSummaryBlock(report: retention) { onShow(.retention) }
                } else {
                    SubscriptionsSectionRow(
                        title: String(localized: "Retention", comment: "kind:section-title · Analytics → Subscriptions"),
                        detail: String(localized: "When someone taps Cancel Subscription", comment: "kind:description · Analytics → Subscriptions"),
                        button: String(localized: "See Retention", comment: "kind:button"),
                        identifier: "analytics.subscriptions.seeRetention"
                    ) { onShow(.retention) }
                }
                AdaptiveGridLayout(minimumWidth: 340, spacing: Spacing.medium) {
                    if !showsBillingNotice {
                        SubscriptionsSectionRow(
                            title: String(localized: "Billing", comment: "kind:section-title · Analytics → Subscriptions"),
                            detail: String(localized: "Subscribers Apple couldn’t charge", comment: "kind:description · Analytics → Subscriptions"),
                            button: String(localized: "See Billing and Plans", comment: "kind:button"),
                            identifier: "analytics.subscriptions.seeBilling"
                        ) { onShow(.billing) }
                    }
                    SubscriptionsSectionRow(
                        title: String(localized: "Offers", comment: "kind:section-title · Analytics → Subscriptions"),
                        detail: String(
                            localized: "Introductory, promotional and win-back offers, and how many people take them",
                            comment: "kind:description · Analytics → Subscriptions"
                        ),
                        button: String(localized: "See Offers", comment: "kind:button"),
                        identifier: "analytics.subscriptions.seeOffers"
                    ) { onShow(.offers) }
                }
                AdaptiveGridLayout(minimumWidth: Metrics.analyticsTableMinWidth, spacing: Spacing.medium) {
                    renewals
                    cancellations
                }
                AdaptiveGridLayout(minimumWidth: Metrics.analyticsTableMinWidth, spacing: Spacing.medium) {
                    products
                    territories
                }
                Text(
                    "Trial → paid: trials ended in this period. \(Image(systemName: RateStanding.better.systemImage)) \(Image(systemName: RateStanding.worse.systemImage)) \(Image(systemName: RateStanding.same.systemImage)) compare with \(appName)’s overall rate. Pacific Time."
                )
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.bottom, Spacing.xLarge)
        }
        .leavesChatRoom()
        .accessibilityIdentifier("analytics.subscriptions")
    }

    @ViewBuilder
    private var notices: some View {
        if showsBillingNotice, let lifecycle {
            AnalyticsNotice(
                tone: .warning,
                text: String(localized: "\(AnalyticsText.count(lifecycle.lost)) subscribers left in \(lifecycle.period.length) days because Apple couldn’t charge them. Billing Grace Period is off for \(appName)."),
                primary: (String(localized: "See Billing and Plans"), { onShow(.billing) }),
                identifier: "analytics.subscriptions.billingNotice"
            )
        }
        if hasPageRows {
            AnalyticsNotice(
                tone: .info,
                text: String(localized: "Apple now says which product page, campaign and source each subscriber came from."),
                primary: (String(localized: "Break It Down by Page"), onBreakDown),
                identifier: "analytics.subscriptions.originNotice"
            )
        }
    }

    /// Subscribers lost to failed charges while Billing Grace Period is off.
    private var showsBillingNotice: Bool {
        guard let lifecycle else { return false }
        return gracePeriod?.isOn == false && lifecycle.lost > 0
    }

    private var renewals: some View {
        box {
            AnalyticsColumns(
                titles: [String(localized: "Renewal rate"), String(localized: "Renewed"), String(localized: "Rate")], widths: Self.renewalWidths
            )
            if report.renewals.isEmpty { empty(String(localized: "No renewals came due in this period.")) }
            ForEach(report.renewals) { renewal in
                Divider()
                AnalyticsColumns(
                    [
                        AnyView(Text("\(renewal.subscription) · \(renewal.periodTitle)")),
                        AnyView(
                            Text("\(AnalyticsText.count(renewal.renewed)) of \(AnalyticsText.count(renewal.due))").foregroundStyle(Palette.label2)
                        ),
                        AnyView(RateLabel(rate: renewal.rate)),
                    ],
                    widths: Self.renewalWidths
                )
            }
        }
    }

    private var cancellations: some View {
        box {
            HStack {
                Text("Cancellations · \(AnalyticsText.count(report.cancellations))").font(.body.weight(.semibold))
                Spacer()
                Text("Apple’s reasons").font(.subheadline).foregroundStyle(Palette.label2)
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.top, Spacing.small)
            ForEach(report.reasons.filter { $0.count > 0 }) { reason in
                ShareBarRow(name: reason.name, detail: reason.detail, count: reason.count, share: reason.share)
            }
            if report.cancellations > 0 {
                let early = String(
                    localized: "\(AnalyticsText.count(report.earlyCancellations)) of \(AnalyticsText.count(report.cancellations)) came before the first renewal."
                )
                HStack(spacing: Spacing.small) {
                    Text(liveRetentionMessages == 0 ? early + " " + String(
                        localized: "No retention message is in use.",
                        comment: "kind:description · Analytics → Subscriptions"
                    ) : early)
                        .font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: Spacing.small)
                    Button("Open Retention") { onAct(.retention, early) }
                        .controlSize(.regular)
                        .accessibilityIdentifier("analytics.subscriptions.openRetention")
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(liveRetentionMessages == 0 ? Palette.warnTint : Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.field))
                .padding(.horizontal, Spacing.medium)
            } else {
                empty(String(localized: "No cancellations in this period."))
            }
            Spacer(minLength: Spacing.small).frame(height: Spacing.small)
        }
    }

    private var products: some View {
        box {
            AnalyticsColumns(
                titles: [
                    String(localized: "Subscription"), String(localized: "Active"), String(localized: "Trial → paid"), String(localized: "Proceeds"),
                ],
                widths: Self.productWidths
            )
            ForEach(report.products) { product in
                Divider()
                AnalyticsColumns(
                    [
                        AnyView(Text(product.name)),
                        AnyView(Text(product.active.map(AnalyticsText.count) ?? "—")),
                        AnyView(RateLabel(rate: product.trialToPaid)),
                        AnyView(Text(AnalyticsText.dollars(product.proceeds))),
                    ],
                    widths: Self.productWidths
                )
            }
        }
    }

    private var territories: some View {
        box {
            AnalyticsColumns(
                titles: [String(localized: "Trial → paid by territory"), String(localized: "Paid"), String(localized: "Rate")],
                widths: Self.territoryWidths
            )
            if report.territories.isEmpty { empty(String(localized: "No trials ended in this period.")) }
            ForEach(report.territories.prefix(12)) { row in
                Divider()
                AnalyticsColumns(
                    [
                        AnyView(territoryName(row)),
                        AnyView(Text(row.trialToPaid.isTooFew ? "" : "\(row.paid) of \(row.ended)").foregroundStyle(Palette.label2)),
                        AnyView(RateLabel(rate: row.trialToPaid)),
                    ],
                    widths: Self.territoryWidths, isOneElement: false
                )
            }
        }
    }

    /// The flag and the name whole; Open Pricing beside them, or under them
    /// when there isn't room.
    private func territoryName(_ row: SubscriptionsReport.TerritoryRow) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            FlagTile(regionCode: row.code)
            FlowLayout(spacing: Spacing.small, lineSpacing: Spacing.xxSmall) {
                Text(row.name)
                if row.trialToPaid.measured?.standing == .worse {
                    Button("Open Pricing for \(row.name)") {
                        onAct(.pricing(territory: row.code), String(localized: "\(row.name): \(row.paid) of \(row.ended) trials became paid."))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Palette.accentText)
                    .font(.subheadline)
                }
            }
        }
    }

    private func card(_ label: String, _ value: String, _ note: String) -> some View {
        Card(padding: Spacing.medium) {
            title(label)
            Text(value).font(.title3.weight(.semibold)).monospacedDigit()
            Text(note).font(.subheadline).foregroundStyle(Palette.label2).monospacedDigit()
        }
    }

    private func title(_ text: String) -> some View {
        Text(text).font(.subheadline.weight(.semibold)).foregroundStyle(Palette.label2)
    }

    private func empty(_ text: String) -> some View {
        Text(text).font(.callout).foregroundStyle(Palette.label2).padding(.horizontal, Spacing.medium).padding(.vertical, Spacing.small)
    }

    private func box(@ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) { content() }
            .padding(.bottom, Spacing.xSmall)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .background(Palette.raised, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Palette.separator, lineWidth: 0.5) }
            .accessibilityElement(children: .contain)
    }
}
