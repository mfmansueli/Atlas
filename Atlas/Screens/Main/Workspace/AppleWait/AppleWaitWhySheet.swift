//
//  AppleWaitWhySheet.swift
//  Atlas
//

import SwiftUI

/// "Why Atlas is waiting" (README-DS §35): what Apple's limit is, that
/// nothing is lost, when it goes on, and that a key of its own helps.
struct AppleWaitWhySheet: View {
    let text: AppleWaitText

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(String(localized: "Why Atlas is waiting", comment: "kind:sheet-title"))
                    .atlasTextStyle(.title2)
                    .accessibilityAddTraits(.isHeader)
                Text(String(
                    localized: "Apple lets each key make a set number of requests an hour. Other tools with the same key count too.",
                    comment: "kind:sheet-body · Why Atlas is waiting"
                ))
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
            }
            Card(padding: 0) {
                VStack(spacing: 0) {
                    row(
                        "checkmark.circle", title: String(localized: "Nothing is lost", comment: "kind:label · Why Atlas is waiting"),
                        detail: String(localized: "Your edits stay on this Mac.", comment: "kind:description · Why Atlas is waiting")
                    )
                    Divider()
                    row("clock", title: String(localized: "It goes on by itself", comment: "kind:label · Why Atlas is waiting"), detail: text.resumes)
                    Divider()
                    row(
                        "key", title: String(localized: "A key only for Atlas helps", comment: "kind:label · Why Atlas is waiting"),
                        detail: String(localized: "Then other tools don’t use up its requests.", comment: "kind:description · Why Atlas is waiting")
                    )
                }
            }
            HStack(spacing: Spacing.small) {
                Spacer(minLength: 0)
                Button(String(localized: "Open Accounts…", comment: "kind:button · Secondary, Why Atlas is waiting; opens Settings")) {
                    dismiss()
                    SettingsNavigation.shared.pane = .accounts
                    openSettings()
                }
                .secondaryButton()
                .accessibilityIdentifier("appleWait.accounts")
                Button(String(localized: "Done", comment: "kind:button · Primary")) { dismiss() }
                    .primaryButton(isDefault: true)
                    .accessibilityIdentifier("appleWait.done")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(Spacing.xxLarge)
        .frame(width: Metrics.appleWaitSheetWidth)
        .onExitCommand { dismiss() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("appleWait.sheet")
    }

    private func row(_ symbol: String, title: String, detail: String) -> some View {
        HStack(spacing: Spacing.medium) {
            Image(systemName: symbol)
                .font(.system(size: Metrics.appleWaitLeadSymbol))
                .foregroundStyle(Palette.accentText)
                .frame(width: Metrics.appleWaitLeadSize, height: Metrics.appleWaitLeadSize)
                .background(Palette.accentTint, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(title)
                    .atlasTextStyle(.headline)
                Text(detail)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Spacing.medium)
        .accessibilityElement(children: .combine)
    }
}
