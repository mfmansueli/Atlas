//
//  EditorFieldProblems.swift
//  Atlas
//

import SwiftUI

/// Under a field: why App Store Connect wouldn't take its text, and what
/// App Review would reject in it.
struct EditorFieldProblems: View {
    let viewModel: StorePageViewModel
    let field: ListingField
    let locale: StoreLocale

    var body: some View {
        if let message = viewModel.validation(of: field, in: locale).message {
            InlineMessage(text: message, systemImage: "exclamationmark.triangle", tint: Palette.err)
                .font(.subheadline)
                .accessibilityIdentifier("storePage.fieldError.\(field.rawValue)")
        }
        let issues = viewModel.guidelineIssues(field, in: locale)
        if !issues.isEmpty {
            InlineMessage.warning(issues.map(\.message).joined(separator: "\n"))
                .font(.subheadline)
                .accessibilityIdentifier("storePage.fieldGuideline.\(field.rawValue)")
        }
    }
}
