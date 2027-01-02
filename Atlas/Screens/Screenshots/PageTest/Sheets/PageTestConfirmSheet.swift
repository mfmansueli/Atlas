//
//  PageTestConfirmSheet.swift
//  Atlas
//

import SwiftUI

/// Asks before stopping, starting or deleting a test at Apple.
struct PageTestConfirmSheet: View {
    let confirmation: PageTestConfirmation
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text(confirmation.title)
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("pageTest.confirm.title")
                Text(confirmation.message)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(confirmation.undo)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: Spacing.small) {
                Spacer(minLength: 0)
                Button(String(localized: "Cancel", comment: "kind:button"), action: onCancel)
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("pageTest.confirm.cancel")
                if confirmation.isDestructive {
                    Button(confirmation.buttonTitle, action: onConfirm)
                        .destructiveButton()
                        .controlSize(.large)
                        .accessibilityIdentifier("pageTest.confirm.action")
                } else {
                    Button(confirmation.buttonTitle, action: onConfirm)
                        .primaryButton(isDefault: true)
                        .accessibilityIdentifier("pageTest.confirm.action")
                }
            }
        }
        .padding(Spacing.xLarge)
        .frame(width: Metrics.pageTestConfirmSheetWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pageTest.confirm")
    }
}
