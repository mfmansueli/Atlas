//
//  PriceScheduleSheet.swift
//  Atlas
//

import SwiftUI

/// When a product's price changes start, from the bottom bar or Review &
/// Push's “Edit…”, and whether a subscription's existing subscribers keep
/// their price. Its increases come with a warning that counts the
/// subscribers Apple may ask to agree. An in-app purchase is bought once,
/// so only the day is asked.
struct PriceScheduleSheet: View {
    let productName: String
    let isInAppPurchase: Bool
    let consent: PriceIncreaseConsent
    let onCancel: () -> Void
    let onSave: (PriceSchedule) -> Void

    @State private var startsOnDate: Bool
    @State private var day: Date
    @State private var preservesCurrentPrice: Bool
    private let days: ClosedRange<Date>

    init(
        productName: String,
        isInAppPurchase: Bool = false,
        schedule: PriceSchedule,
        consent: PriceIncreaseConsent,
        today: Date,
        onCancel: @escaping () -> Void,
        onSave: @escaping (PriceSchedule) -> Void
    ) {
        self.productName = productName
        self.isInAppPurchase = isInAppPurchase
        self.consent = consent
        self.onCancel = onCancel
        self.onSave = onSave
        let days = ManualPriceDays.range(today: today)
        self.days = isInAppPurchase ? days : days.lowerBound ... .distantFuture
        _startsOnDate = State(initialValue: schedule.isScheduled)
        _day = State(initialValue: PriceStartCard.firstDay(schedule.startDay, today: today))
        _preservesCurrentPrice = State(initialValue: schedule.preservesCurrentPrice)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text("Schedule Price Changes")
                    .font(.title2.weight(.semibold))
                Text("Applies to every price change in this push for \(productName).")
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
            }
            .padding(.horizontal, Spacing.xLarge)
            .padding(.top, Spacing.xLarge)
            .padding(.bottom, Spacing.medium)
            VStack(alignment: .leading, spacing: Spacing.medium) {
                startCard
                if isInAppPurchase {
                    Text("Until that day, people pay today’s prices.", comment: "kind:sheet-body")
                        .font(.callout)
                        .foregroundStyle(Palette.label2)
                } else {
                    keepCard
                    consentNote
                }
            }
            .padding(.horizontal, Spacing.xLarge)
            .padding(.bottom, Spacing.large)
            Divider()
            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("pricing.schedule.cancel")
                Button("Save") { onSave(schedule) }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("pricing.schedule.save")
            }
            .buttonBorderShape(.capsule)
            .padding(.horizontal, Spacing.xLarge)
            .padding(.vertical, Spacing.medium)
        }
        .frame(width: 580)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.scheduleSheet")
    }

    private var schedule: PriceSchedule {
        PriceSchedule(startDay: startsOnDate ? PriceSchedule.day(of: day) : nil, preservesCurrentPrice: preservesCurrentPrice)
    }

    private var startCard: some View {
        PriceStartCard(
            startsOnDate: $startsOnDate,
            day: $day,
            days: days,
            soonestNote: isInAppPurchase
                ? String(localized: "Once Apple has processed the push.", comment: "kind:sheet-body")
                : String(localized: "The next day once the subscription is approved.", comment: "kind:sheet-body"),
            identifier: "pricing.schedule"
        )
    }

    @ViewBuilder private var consentNote: some View {
        if consent.isEmpty {
            Text("No increases, so no subscriber has to agree.")
                .font(.callout)
                .foregroundStyle(Palette.label2)
        } else {
            ConsentWarningBox(consent: consent)
        }
    }

    private var keepCard: some View {
        Card(padding: Spacing.medium) {
            Toggle(isOn: $preservesCurrentPrice) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Keep the current price for existing subscribers")
                    Text("Only new subscribers get increases. Decreases reach everyone.")
                        .font(.subheadline)
                        .foregroundStyle(Palette.label2)
                }
            }
            .toggleStyle(.checkbox)
            .accessibilityIdentifier("pricing.schedule.keep")
        }
    }
}
