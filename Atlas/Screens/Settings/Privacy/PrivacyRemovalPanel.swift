//
//  PrivacyRemovalPanel.swift
//  Atlas
//

import SwiftUI

/// "Remove All Keys and Data…", asked in place (README-DS §9, risk level
/// 4: confirm in place, naming what goes): every key, password, assistant
/// and unpushed change leaves this Mac, Atlas quits, and nothing changes in
/// App Store Connect. What the sandbox doesn't let Atlas remove is named
/// with its place, and Show in Finder.
struct PrivacyRemovalPanel: View {
    var leftovers = LocalDataLeftovers()
    /// Remove and Quit clicked: assistants are being told, then Atlas quits.
    var isRemoving = false
    var onShowHelper: @MainActor () -> Void = ClaudeCodeHelperInstaller.reveal
    let onCancel: () -> Void
    let onRemove: () -> Void

    static var title: String {
        String(localized: "Remove all keys and data from this Mac?", comment: "kind:confirmation")
    }

    static var detail: String {
        String(localized: """
        Deletes every App Store Connect key, API key, App Review password and paired assistant, every campaign link in \
        the list, and every unpushed draft, suggestion and change. Atlas quits. Nothing changes in App Store Connect.
        """, comment: "kind:confirmation")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(Self.title)
                .atlasTextStyle(.headline)
                .foregroundStyle(Palette.err)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("settings.privacy.removeAll.title")
            Text(Self.detail)
                .atlasTextStyle(.callout)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("settings.privacy.removeAll.detail")
            if !leftovers.isEmpty { stays }
            HStack(spacing: Spacing.small) {
                if isRemoving {
                    ProgressView()
                        .controlSize(.small)
                    Text("Removing…", comment: "kind:loading · Remove All Keys and Data…")
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                }
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("settings.privacy.removeAll.cancel")
                Button("Remove and Quit", role: .destructive, action: onRemove)
                    // Destructive (README — Design system §4): secondary, red label.
                    .destructiveButton()
                    .accessibilityIdentifier("settings.privacy.removeAll.confirm")
            }
            .controlSize(.regular)
            .disabled(isRemoving)
        }
        .padding(Spacing.medium)
        .background(Palette.errTint, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("settings.privacy.removeAll.panel")
    }
}

extension PrivacyRemovalPanel {
    /// "What stays", with the place.
    private var stays: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text("What stays on this Mac", comment: "kind:confirmation · title over what Atlas can’t remove")
                .atlasTextStyle(.headline)
                .accessibilityAddTraits(.isHeader)
            if let text = leftovers.helperText {
                Text(text)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("settings.privacy.removeAll.helper")
                Button("Show in Finder", action: onShowHelper)
                    .plainButton()
                    .accessibilityIdentifier("settings.privacy.removeAll.showHelper")
            }
            if let text = leftovers.assistantsText {
                Text(text)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("settings.privacy.removeAll.assistants")
            }
        }
        .atlasTextStyle(.callout)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("settings.privacy.removeAll.stays")
    }
}

#Preview {
    PrivacyRemovalPanel(
        leftovers: LocalDataLeftovers(helperPath: "~/Library/Application Scripts/com.lima.atlas/helper.zsh", assistants: ["Cursor"]),
        onCancel: {}, onRemove: {}
    )
    .padding()
    .frame(width: 480)
}
