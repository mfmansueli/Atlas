//
//  AlsoAppleModelSection.swift
//  Atlas
//

import SwiftUI

/// Settings → AI Assistants → "Also use Apple's model for" (board 113),
/// beside an assistant or an API key, and only on a Mac that can run it.
/// Both switches are off until the person turns them on.
struct AlsoAppleModelSection: View {
    @Bindable var apple: AppleModelCenter

    var body: some View {
        Section {
            Toggle(isOn: $apple.alsoWritesReplies) {
                SettingsRowLabel(
                    title: "Review replies",
                    caption: String(
                        localized: "Drafts on this Mac, even when your assistant isn’t running.",
                        comment: "kind:description · Also use Apple’s model for review replies"
                    )
                )
            }
            .accessibilityIdentifier("settings.apple.replies")
            Toggle(isOn: $apple.alsoWritesSummaries) {
                SettingsRowLabel(
                    title: "Summaries of reviews",
                    caption: String(
                        localized: "What people write about, until your assistant groups them.",
                        comment: "kind:description · Also use Apple’s model for summaries of reviews"
                    )
                )
            }
            .accessibilityIdentifier("settings.apple.summaries")
        } header: {
            Text("Also use Apple’s model for", comment: "kind:section-title · Settings → AI Assistants")
        } footer: {
            Text(footer)
                .atlasTextStyle(.footnote)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("settings.apple.state")
        }
        .toggleStyle(.switch)
        .disabled(!apple.state.canBeChosen)
    }

    /// Why the switches wait, or what turning them on means.
    private var footer: String {
        if apple.state != .ready, let line = apple.state.line { return line }
        return String(
            localized: "Needs Apple Intelligence. Nothing leaves this Mac, and you send every reply it drafts.",
            comment: "kind:description · under Also use Apple’s model for"
        )
    }
}
