//
//  KeyLimitsStep.swift
//  Atlas
//

import SwiftUI

/// "Connected with your own key" (board 113, `co-limits`): what it does
/// and what Apple keeps for team keys, right after Connect. The line under
/// the title has only what Apple gives: a team's name when there is one
/// and how many apps the key sees; the API doesn't say the person's role.
struct KeyLimitsStep: View {
    let check: KeyAccessCheck
    let layout: WelcomeLayout
    let onContinue: () -> Void

    var body: some View {
        SetupStepPage(isShort: layout.isShort) {
            SetupStepTitle(
                eyebrow: String(localized: "Step 1 of 2", comment: "kind:label"),
                title: Text("Connected with your own key", comment: "kind:title · after Connect with your own key"),
                subtitle: Text(Self.subtitle(for: check)), isShort: layout.isShort, identifier: "setup.limits"
            )
            Card(padding: Spacing.large) {
                VStack(alignment: .leading, spacing: Spacing.medium) {
                    heading(String(localized: "Works", comment: "kind:section-title · what your own key does"))
                    ForEach(KeyLimit.working) { KeyLimitRow(limit: $0) }
                    Divider()
                    heading(String(localized: "Doesn’t work with your own key", comment: "kind:section-title · what your own key can’t read"))
                    ForEach(KeyLimit.missing) { KeyLimitRow(limit: $0) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Card(padding: Spacing.large) {
                Text(
                    "Apple keeps sales and finance for team keys. An Admin can add one in Settings → Accounts.",
                    comment: "kind:description · after Connect with your own key"
                )
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } footer: {
            SetupStepFooter(note: String(localized: "The key never leaves this Mac. Every request is signed here and sent straight to Apple.")) {
                Button("Continue", action: onContinue)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("setup.continue")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("setup.limits.view")
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .atlasTextStyle(.headline)
            .accessibilityAddTraits(.isHeader)
    }

    /// "Northpier Studio · 6 apps", or "6 apps".
    static func subtitle(for check: KeyAccessCheck) -> String {
        [check.teamName, check.appsText].compactMap(\.self).joined(separator: " · ")
    }
}
