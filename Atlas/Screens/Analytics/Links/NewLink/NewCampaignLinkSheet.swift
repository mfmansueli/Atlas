//
//  NewCampaignLinkSheet.swift
//  Atlas
//

import SwiftUI

/// New Link… (board 109): the link's name, the page it opens and the
/// address as it changes. Copy Link makes it and copies it; nothing is sent
/// to Apple. The first time, it asks for the account's provider number too.
struct NewCampaignLinkSheet: View {
    @Bindable var link: NewCampaignLink
    /// True when the link is new, false when the name was taken.
    let onCopied: (Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @FocusState private var isNameFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.large) {
                heading
                if link.asksProviderNumber { provider }
                name
                NewCampaignLinkPagePicker(link: link)
                address
            }
            .padding(Spacing.xLarge)
            Divider()
            footer
                .padding(.horizontal, Spacing.xLarge)
                .padding(.vertical, Spacing.medium)
        }
        .frame(width: Metrics.newLinkSheetWidth)
        .task { await link.links.loadPages() }
        .onAppear { isNameFocused = !link.asksProviderNumber }
        .onChange(of: link.name) { _, text in
            // Stops at 30, and drops a space typed first.
            let kept = CampaignLinkName.typed(text)
            if kept != text { link.name = kept }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("links.newSheet")
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text("New Link", comment: "kind:title · New campaign link sheet")
                .atlasTextStyle(.title2)
                .accessibilityAddTraits(.isHeader)
            Text("One link for each place, so you can tell them apart.", comment: "kind:description · New campaign link sheet")
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
        }
    }

    // MARK: - Provider number, the first time

    private var provider: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            ProviderNumberField(text: $link.providerText, reading: link.providerReading, accountName: link.links.account?.name)
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                Text("Once for all your apps. In Campaigns, make any link and paste it here.", comment: "kind:hint · New campaign link sheet, provider number")
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Link(destination: AppStoreConnectWebPage.analytics(appID: link.links.app.id)) {
                    Text("Open App Store Connect", comment: "kind:button")
                        .atlasTextStyle(.subheadline)
                }
                .accessibilityIdentifier("links.new.openAppStoreConnect")
            }
        }
    }

    // MARK: - Name

    private var name: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
                Text("Name", comment: "kind:label")
                    .atlasTextStyle(.headline)
                Text("people can read it in the link", comment: "kind:hint · New campaign link sheet, beside Name")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                Spacer(minLength: Spacing.small)
                Text(verbatim: link.counter)
                    .atlasTextStyle(.callout)
                    .monospacedDigit()
                    .foregroundStyle(Palette.label2)
                    .accessibilityLabel(Text("\(link.name.count) of \(CampaignLinkName.limit) characters", comment: "kind:accessibility-label"))
                    .accessibilityIdentifier("links.new.counter")
            }
            TextField(String(localized: "Name", comment: "kind:label"), text: $link.name)
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .focused($isNameFocused)
                .accessibilityHint(Text("people can read it in the link", comment: "kind:hint · New campaign link sheet, beside Name"))
                .accessibilityIdentifier("links.new.name")
            if let problem = link.problem {
                Text(problem)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.warn)
                    .lineLimit(2)
                    .accessibilityIdentifier("links.new.problem")
            } else if link.existing != nil {
                Text("You have this link already. Copy Link copies it again.", comment: "kind:hint · New campaign link sheet: the name is taken")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(2)
                    .accessibilityIdentifier("links.new.existing")
            }
        }
    }

    // MARK: - Address

    private var address: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text("Link", comment: "kind:label · New campaign link sheet: the address")
                .atlasTextStyle(.headline)
                .accessibilityHidden(true)
            Text(verbatim: link.addressText)
                .font(.callout.monospaced())
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.small)
                .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityLabel(Text("Link", comment: "kind:label · New campaign link sheet: the address"))
                .accessibilityValue(Text(verbatim: link.addressText))
                .accessibilityIdentifier("links.new.address")
        }
    }

    private var footer: some View {
        HStack(spacing: Spacing.small) {
            Text("Nothing is sent to Apple.", comment: "kind:hint · New campaign link sheet")
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(String(localized: "Cancel", comment: "kind:button"), role: .cancel) { dismiss() }
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("links.new.cancel")
            Button(String(localized: "Copy Link", comment: "kind:button · New campaign link sheet: makes the link and copies it")) {
                let isNew = link.existing == nil
                guard link.copyLink() else { return }
                dismiss()
                onCopied(isNew)
            }
            .primaryButton(isDefault: true)
            .disabled(link.url == nil)
            .accessibilityIdentifier("links.new.copy")
        }
    }
}
