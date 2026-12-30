//
//  WaysToPayConfirmationSheet.swift
//  Atlas
//

import SwiftUI

/// Asks before Stop Offering and Cancel the Change: what happens, to whom
/// and when, then the button that does it.
struct WaysToPayConfirmationSheet: View {
    let confirmation: WaysToPayConfirmation
    /// The new prices' day, for a cancel.
    let day: String?
    let onKeep: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text(confirmation.title)
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("waysToPay.confirm.title")
                Text(confirmation.message(day: day))
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Nothing is sent until you push. Undo it in Review & Push.", comment: "kind:safety-line")
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: Spacing.small) {
                Spacer(minLength: 0)
                Button(confirmation.keepTitle, action: onKeep)
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("waysToPay.confirm.keep")
                Button(confirmation.actionTitle, action: onConfirm)
                    .destructiveButton()
                    .accessibilityIdentifier("waysToPay.confirm.action")
            }
        }
        .padding(Spacing.xLarge)
        .frame(width: Metrics.payConfirmationSheetWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("waysToPay.confirmation")
    }
}
