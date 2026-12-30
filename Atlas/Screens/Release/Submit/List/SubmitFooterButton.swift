//
//  SubmitFooterButton.swift
//  Atlas
//

import SwiftUI

/// A button of the footer: Return is the filled one's, Esc closes.
struct SubmitFooterButton: View {
    let button: SubmitButton
    let perform: (SubmitAction) -> Void

    var body: some View {
        Group {
            switch button.role {
            case .primary: label.primaryButton(isDefault: true)
            case .secondary: label.secondaryButton()
            case .destructive:
                Button(button.title, role: .destructive) { perform(button.action) }
                    .destructiveButton()
                    .controlSize(.large)
            }
        }
        .disabled(!button.isEnabled)
        .accessibilityIdentifier("submit.\(button.id)")
    }

    private var label: some View {
        Button(button.title) { perform(button.action) }
    }
}
