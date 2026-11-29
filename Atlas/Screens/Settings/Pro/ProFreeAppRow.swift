//
//  ProFreeAppRow.swift
//  Atlas
//

import SwiftUI

/// Settings → Atlas Pro in Free: the app Free manages and Switch App…,
/// once a month (board 102's “You can switch apps once a month in
/// Settings.”). Switch App… shows “Which app is yours to manage on
/// Free?” again in the main window.
struct ProFreeAppRow: View {
    let pro: ProGate

    var body: some View {
        let next = pro.nextFreeAppSwitch()
        HStack(alignment: .firstTextBaseline) {
            SettingsRowLabel(title: "Free app", caption: caption(next: next))
            Spacer()
            Text(pro.freeAppName ?? "")
                .foregroundStyle(Palette.label2)
            Button(String(localized: "Switch App…", comment: "kind:button")) {
                pro.requestFreeAppSwitch()
                AtlasLifecycle.shared.showMainWindow()
            }
            .disabled(next != nil)
            .accessibilityIdentifier("settings.pro.switchFreeApp")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("settings.pro.freeApp")
    }

    private func caption(next: Date?) -> String {
        guard let next else { return String(localized: "You can switch apps once a month.", comment: "kind:hint") }
        let day = next.formatted(.dateTime.month(.abbreviated).day())
        return String(localized: "You can switch again on \(day).", comment: "kind:hint")
    }
}
