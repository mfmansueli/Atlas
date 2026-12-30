//
//  AccountsSampleSections.swift
//  Atlas
//

import SwiftUI

/// Settings → Accounts while the Sample App is open (README-DS §29):
/// without an account, the way to connect one; then the sample, with Start
/// Over and, next to an account, the way back to it.
struct AccountsSampleSections: View {
    let sample: SampleSession
    /// Nil without a key.
    let account: TeamAccount?

    var body: some View {
        if account == nil {
            Section(SampleText.yourAccount) {
                HStack(spacing: Spacing.medium) {
                    SettingsRowLabel(title: LocalizedStringKey(SampleText.noAccount), caption: SampleText.noAccountDetail)
                    Spacer(minLength: Spacing.medium)
                    Button(SampleText.connect) { SampleWindow.connect(sample) }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("settings.sample.connect")
                }
            }
        }
        Section {
            HStack(alignment: .top, spacing: Spacing.medium) {
                AppIconTile(name: SampleApps.lumen.name, icon: SampleApps.lumen.icon, size: 30)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: Spacing.xSmall) {
                        Text(SampleText.menuTitle)
                            .font(.body.weight(.semibold))
                        Pill(text: SampleText.openNow)
                    }
                    Text(SampleText.accountsDetail(SampleApps.lumen.name))
                        .font(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: Spacing.medium)
                HStack(spacing: Spacing.xSmall) {
                    Button(SampleText.startOver) { sample.startOver() }
                        .accessibilityIdentifier("settings.sample.startOver")
                    if let title = sample.backTitle(account: account) {
                        Button(title) { SampleWindow.leave(sample) }
                            .accessibilityIdentifier("settings.sample.back")
                    }
                }
            }
            .padding(.vertical, Spacing.xSmall)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("settings.sample")
        } header: {
            Text(SampleText.sectionTitle)
        } footer: {
            if account == nil {
                Text(SampleText.accountsFootnote)
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
