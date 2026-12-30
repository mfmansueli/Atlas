//
//  WaysToPayStartsRow.swift
//  Atlas
//

import SwiftUI

/// "New prices start": right away when you push, or on a day. Only for a way
/// to pay that's on the App Store already; a first set-up has no day.
struct WaysToPayStartsRow: View {
    let way: WayToPay
    /// "2027-01-15"; nil is right away.
    @Binding var startDay: String?
    let today: Date
    /// The first day Apple takes, in days from today.
    var fewestDays = 1

    @State private var isChoosing = false

    var body: some View {
        WaysToPaySettingRow(
            title: String(localized: "New prices start", comment: "kind:field-label"),
            detail: startDay.map(WaysToPayText.longDay) ?? String(localized: "Right away, when you push", comment: "kind:value")
        ) {
            Button(title) { isChoosing = true }
                .secondaryButton()
                .popover(isPresented: $isChoosing, arrowEdge: .bottom) {
                    WaysToPayStartsPopover(startDay: $startDay, today: today, fewestDays: fewestDays)
                }
                .accessibilityIdentifier("waysToPay.\(way.rawValue).changeStart")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("waysToPay.\(way.rawValue).starts")
    }

    private var title: String {
        startDay == nil
            ? String(localized: "Change…", comment: "kind:button")
            : String(localized: "Change Date…", comment: "kind:button")
    }
}
