//
//  WaysToPayStartsPopover.swift
//  Atlas
//

import SwiftUI

/// When new prices start: right away, or on a day from tomorrow on.
struct WaysToPayStartsPopover: View {
    @Binding var startDay: String?
    let today: Date
    let fewestDays: Int

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            RadioRow(
                title: String(localized: "Right away", comment: "kind:option"),
                detail: String(localized: "When you push. Apple takes about a day.", comment: "kind:hint"),
                isSelected: startDay == nil
            ) { startDay = nil }
                .accessibilityIdentifier("waysToPay.starts.now")
            RadioRow(
                title: String(localized: "On a date", comment: "kind:option"),
                detail: String(localized: "Today’s prices stay until then.", comment: "kind:hint"),
                isSelected: startDay != nil
            ) {
                if startDay == nil { startDay = PriceSchedule.day(of: suggested) }
            }
            .accessibilityIdentifier("waysToPay.starts.onDate")
            if startDay != nil {
                DatePicker(
                    String(localized: "Start date", comment: "kind:field-label"), selection: day, in: earliest..., displayedComponents: .date
                )
                .datePickerStyle(.field)
                .labelsHidden()
                .padding(.leading, Spacing.xxxLarge)
                .accessibilityLabel(String(localized: "Start date", comment: "kind:field-label"))
                .accessibilityIdentifier("waysToPay.starts.date")
            }
        }
        .padding(Spacing.medium)
        .frame(width: Metrics.payStartsPopoverWidth, alignment: .leading)
    }

    private var earliest: Date { date(after: fewestDays) }
    private var suggested: Date { date(after: max(fewestDays, 7)) }

    private func date(after days: Int) -> Date {
        let calendar = Calendar.current
        return calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: today)) ?? today
    }

    private var day: Binding<Date> {
        Binding {
            max(startDay.flatMap { PriceSchedule.date(ofDay: $0) } ?? suggested, earliest)
        } set: {
            startDay = PriceSchedule.day(of: $0)
        }
    }
}
