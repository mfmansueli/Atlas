//
//  PromotedSheetFooter.swift
//  Atlas
//

import SwiftUI

/// The bottom of the Promoted page's sheets: what happens next, Cancel and
/// Add to Review & Push.
struct PromotedSheetFooter: View {
    let note: String
    let canAdd: Bool
    let onCancel: () -> Void
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: Spacing.small) {
                Text(note)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                // The note wraps in a longer language, never the buttons.
                HStack(spacing: Spacing.small) {
                    Button(String(localized: "Cancel", comment: "kind:button"), action: onCancel)
                        .secondaryButton()
                        .keyboardShortcut(.cancelAction)
                        .accessibilityIdentifier("pricing.promoted.sheet.cancel")
                    Button(String(localized: "Add to Review & Push", comment: "kind:button"), action: onAdd)
                        .primaryButton(isDefault: true)
                        .disabled(!canAdd)
                        .accessibilityIdentifier("pricing.promoted.sheet.add")
                }
                .fixedSize()
            }
            .padding(.horizontal, Spacing.xLarge)
            .padding(.vertical, Spacing.medium)
        }
    }
}
