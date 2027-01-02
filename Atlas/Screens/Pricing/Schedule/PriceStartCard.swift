//
//  PriceStartCard.swift
//  Atlas
//

import SwiftUI

/// When new prices start: as soon as Apple allows, or on a day the person
/// picks. The same control for a subscription's prices, an in-app
/// purchase's and the app's own.
struct PriceStartCard: View {
    @Binding var startsOnDate: Bool
    @Binding var day: Date
    /// The days Apple takes.
    let days: ClosedRange<Date>
    /// Under "As soon as Apple allows": when that is, or why there's no
    /// other choice.
    let soonestNote: String
    var canSchedule = true
    /// "pricing.schedule": its controls are "….start" and "….date".
    let identifier: String

    var body: some View {
        Card(padding: Spacing.medium) {
            Picker("Start", selection: $startsOnDate) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("As soon as Apple allows", comment: "kind:sheet-title")
                    Text(soonestNote)
                        .font(.subheadline)
                        .foregroundStyle(Palette.label2)
                }
                .tag(false)
                Text("On a date").tag(true)
            }
            .pickerStyle(.radioGroup)
            .labelsHidden()
            .disabled(!canSchedule)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .bottomTrailing) {
                DatePicker("Start date", selection: $day, in: days, displayedComponents: .date)
                    .labelsHidden()
                    .datePickerStyle(.stepperField)
                    .disabled(!startsOnDate || !canSchedule)
                    .accessibilityLabel(String(localized: "Start date"))
                    .accessibilityIdentifier("\(identifier).date")
            }
            .accessibilityIdentifier("\(identifier).start")
        }
    }

    /// The day the control opens on: the one set, unless it has passed,
    /// else a week from today.
    static func firstDay(_ startDay: String?, today: Date, in calendar: Calendar = .current) -> Date {
        let day = startDay.flatMap { PriceSchedule.date(ofDay: $0, in: calendar) }
        if let day, day > today { return day }
        return calendar.date(byAdding: .day, value: 7, to: calendar.startOfDay(for: today)) ?? today
    }
}
