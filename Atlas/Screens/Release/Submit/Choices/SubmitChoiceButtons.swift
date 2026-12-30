//
//  SubmitChoiceButtons.swift
//  Atlas
//

import SwiftUI

/// Cancel and the one filled button of a page over the list. Both go back
/// to it.
struct SubmitChoiceButtons: View {
    let model: SubmitSheetModel
    let title: String
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        HStack(spacing: Spacing.small) {
            Button(String(localized: "Cancel")) { Task { await model.perform(.back) } }
                .secondaryButton()
                .accessibilityIdentifier("submit.back")
            Button(title, action: action)
                .primaryButton(isDefault: true)
                .disabled(!isEnabled)
                .accessibilityIdentifier("submit.use")
        }
    }
}
