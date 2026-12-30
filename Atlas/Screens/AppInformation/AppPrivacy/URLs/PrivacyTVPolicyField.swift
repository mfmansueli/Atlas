//
//  PrivacyTVPolicyField.swift
//  Atlas
//

import SwiftUI

/// The policy's text for Apple TV in one language, under its URLs: only for
/// an app with a tvOS version, which Apple requires it from.
struct PrivacyTVPolicyField: View {
    let table: PrivacyURLsTable
    let locale: StoreLocale
    let viewModel: AppPrivacyViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(
                "Apple TV Privacy Policy, the whole text · required",
                comment: "kind:field-label · App Privacy, the policy’s text on tvOS, which has no browser"
            )
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label2)
            .accessibilityHidden(true)
            TextField(label, text: text, prompt: Text("Required"), axis: .vertical)
                .lineLimit(1...6)
                .textFieldStyle(.roundedBorder)
                .labelsHidden()
                .accessibilityLabel(Text(label))
                .accessibilityIdentifier("appInformation.appPrivacy.urls.\(locale.code).tvPolicy")
            if let problem = table.tvPolicyProblem(locale) {
                Text(problem)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.err)
            }
            // An assistant's suggested text, under the field.
            if let owner = viewModel.owner {
                AppInformationFieldSuggestions(viewModel: owner, slot: .appleTVPolicy(locale))
                    .padding(.horizontal, -(Spacing.medium + 2))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var text: Binding<String> {
        Binding(get: { table.tvPolicyText(locale) }, set: { viewModel.setTVPolicy(locale, to: $0) })
    }

    private var label: String {
        "\(AppInformationChangeBuilder.tvPolicyTitle), \(locale.name)"
    }
}
