//
//  WinBackSettingsFields.swift
//  Atlas
//

import SwiftUI

/// A win-back offer's settings, in New Win-Back Offer… and Edit…: who's
/// eligible (months paid, months since they left, months between offers),
/// when it runs, its priority and whether Apple promotes it on the App
/// Store. Once the offer is live only its priority changes.
struct WinBackSettingsFields: View {
    @Binding var settings: WinBackOfferSettings
    let identifier: String
    var isLive = false

    private var months: ClosedRange<Int> { SubscriptionOfferRules.sinceMonths }

    var body: some View {
        Section {
            Stepper {
                Text("Paid at least \(settings.eligibility.paidMonths) months")
            } onIncrement: {
                step(to: SubscriptionOfferRules.paidMonths.first { $0 > settings.eligibility.paidMonths })
            } onDecrement: {
                step(to: SubscriptionOfferRules.paidMonths.last { $0 < settings.eligibility.paidMonths })
            }
            .accessibilityIdentifier("\(identifier).paidMonths")
            Stepper(value: minimum, in: months) {
                Text("Left at least \(settings.eligibility.sinceLastSubscribed.lowerBound) months ago")
            }
            .accessibilityIdentifier("\(identifier).sinceMinimum")
            Stepper(value: maximum, in: months) {
                Text("Left at most \(settings.eligibility.sinceLastSubscribed.upperBound) months ago")
            }
            .accessibilityIdentifier("\(identifier).sinceMaximum")
            Toggle("Wait between offers", isOn: hasWait)
                .accessibilityIdentifier("\(identifier).hasWait")
            if let wait = settings.eligibility.waitMonths {
                Stepper(value: Binding { wait } set: { settings.eligibility.waitMonths = $0 }, in: SubscriptionOfferRules.waitMonths) {
                    Text("\(wait) months between offers")
                }
                .accessibilityIdentifier("\(identifier).waitMonths")
            }
        } header: {
            Text("Who can get it")
        } footer: {
            note(settings.eligibility.summary)
        }
        .disabled(isLive)
        Section {
            if isLive {
                LabeledContent("Starts", value: settings.startDate.formatted(date: .abbreviated, time: .omitted))
            } else {
                DatePicker(
                    "Starts", selection: $settings.startDate, in: SubscriptionOfferRules.earliestWinBackStart(today: .now)..., displayedComponents: .date
                )
                .accessibilityIdentifier("\(identifier).start")
            }
            Toggle("End date", isOn: hasEnd)
                .accessibilityIdentifier("\(identifier).hasEnd")
            if let end = settings.endDate {
                DatePicker("Ends", selection: Binding { end } set: { settings.endDate = $0 }, displayedComponents: .date)
                    .accessibilityIdentifier("\(identifier).end")
            }
        } header: {
            Text("When")
        } footer: {
            note(datesNote)
        }
        .disabled(isLive)
        Section {
            Picker("Priority", selection: $settings.priority) {
                ForEach(WinBackOfferPriority.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .accessibilityIdentifier("\(identifier).priority")
            Picker("Shown", selection: $settings.promotionIntent) {
                ForEach(WinBackPromotionIntent.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.radioGroup)
            .disabled(isLive)
            .accessibilityIdentifier("\(identifier).promotion")
        } header: {
            Text("Where Apple shows it")
        } footer: {
            note(String(localized: "Apple shows high-priority win-back offers first."))
        }
    }

    private var datesNote: String {
        if isLive {
            String(
                localized: "It’s on the App Store, so only its priority can change. Delete it to end it.",
                comment: "kind:footnote · Editing a live win-back offer"
            )
        } else {
            String(
                localized: "It runs for 3 days or more. Without an end it runs until you delete it.",
                comment: "kind:footnote · A win-back offer’s dates"
            )
        }
    }

    /// Apple takes 1 to 24 months, then whole years up to five.
    private func step(to months: Int?) {
        if let months { settings.eligibility.paidMonths = months }
    }

    private var minimum: Binding<Int> {
        Binding {
            settings.eligibility.sinceLastSubscribed.lowerBound
        } set: { value in
            settings.eligibility.sinceLastSubscribed = value...max(value, settings.eligibility.sinceLastSubscribed.upperBound)
        }
    }

    private var maximum: Binding<Int> {
        Binding {
            settings.eligibility.sinceLastSubscribed.upperBound
        } set: { value in
            settings.eligibility.sinceLastSubscribed = min(value, settings.eligibility.sinceLastSubscribed.lowerBound)...value
        }
    }

    private var hasWait: Binding<Bool> {
        Binding { settings.eligibility.waitMonths != nil } set: { settings.eligibility.waitMonths = $0 ? 6 : nil }
    }

    private var hasEnd: Binding<Bool> {
        Binding {
            settings.endDate != nil
        } set: {
            settings.endDate = $0 ? Calendar.current.date(byAdding: .month, value: 1, to: settings.startDate) : nil
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
    }
}
