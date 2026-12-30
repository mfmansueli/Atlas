//
//  ConnectAppleAdsSheet.swift
//  Atlas
//

import SwiftUI

/// Connect Apple Ads (README-DS §25): three steps in Apple Ads with a key
/// Atlas made, the three IDs it shows after, and one real question to
/// check them. The same sheet changes a connection: the one in use stays
/// until the new one works.
struct ConnectAppleAdsSheet: View {
    let store: AppleAdsStore

    @State private var ids: AppleAdsIDs
    @State private var publicKey: String?
    @State private var isCopied = false
    @State private var isConnecting = false
    @State private var error: AppleAdsError?
    @Environment(\.dismiss) private var dismiss

    static let appleAdsURL = URL(string: "https://ads.apple.com")

    init(store: AppleAdsStore, ids: AppleAdsIDs = AppleAdsIDs()) {
        self.store = store
        _ids = State(initialValue: ids)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.large) {
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text("Connect Apple Ads", comment: "kind:title · the sheet")
                        .atlasTextStyle(.title2)
                        .accessibilityAddTraits(.isHeader)
                    Text(
                        "Only to read the popularity score. Atlas never makes or changes an ad.",
                        comment: "kind:description · Connect Apple Ads"
                    )
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                }
                steps
                fields
                if let error {
                    ErrorCopyMessage(copy: error.copy)
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("appleAds.error")
                }
            }
            .padding(Spacing.xLarge)
            Divider()
            footer
        }
        .frame(width: Metrics.connectAppleAdsWidth)
        .task {
            do throws(AppleAdsError) { publicKey = try store.publicKey() } catch let refusal { error = refusal }
        }
        .interactiveDismissDisabled(isConnecting)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("appleAds.connect")
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                ConnectStepRow(number: 1, step: Text("In Apple Ads, invite an API user who can only read.", comment: "kind:step · Connect Apple Ads"))
                    .help(String(
                        localized: "Account Settings → User Management → Invite Users, with the role API Account Read Only.",
                        comment: "kind:tooltip · Connect Apple Ads, the first step"
                    ))
                Spacer(minLength: 0)
                if let url = Self.appleAdsURL {
                    Link(destination: url) { Text("Open Apple Ads", comment: "kind:button · Connect Apple Ads") }
                        .atlasTextStyle(.callout)
                        .fixedSize()
                        .accessibilityIdentifier("appleAds.open")
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                ConnectStepRow(
                    number: 2, step: Text("Signed in as them, paste this key in Account Settings → API.", comment: "kind:step · Connect Apple Ads")
                )
                Spacer(minLength: 0)
                Button(action: copyKey) {
                    Text(copyTitle)
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .fixedSize()
                .disabled(publicKey == nil)
                .accessibilityIdentifier("appleAds.copyKey")
            }
            ConnectStepRow(number: 3, step: Text("Paste the three IDs it shows.", comment: "kind:step · Connect Apple Ads"))
        }
    }

    private var copyTitle: String {
        isCopied
            ? String(localized: "Copied", comment: "kind:button · Connect Apple Ads, after Copy Public Key")
            : String(localized: "Copy Public Key", comment: "kind:button · Connect Apple Ads")
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            field(
                String(localized: "Client ID", comment: "kind:field-label · Connect Apple Ads"),
                text: $ids.clientID, example: "SEARCHADS.27478e71…", identifier: "clientID"
            )
            field(
                String(localized: "Team ID", comment: "kind:field-label · Connect Apple Ads"),
                text: $ids.teamID, example: "SEARCHADS.27478e71…", identifier: "teamID"
            )
            field(
                String(localized: "Key ID", comment: "kind:field-label · Connect Apple Ads"),
                text: $ids.keyID, example: "bacaebda-e219-41ee…", identifier: "keyID"
            )
        }
        .disabled(isConnecting)
        // The IDs are one block in Apple Ads: pasted in any field, it fills
        // the three.
        .onChange(of: ids) { _, new in
            error = nil
            for text in [new.clientID, new.teamID, new.keyID] {
                if let block = AppleAdsIDs(block: text) { ids = block }
            }
        }
    }

    private func field(_ label: String, text: Binding<String>, example: String, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(label)
                .atlasTextStyle(.callout)
                .fontWeight(.semibold)
                .accessibilityHidden(true)
            TextField(label, text: text, prompt: Text(verbatim: example))
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .controlSize(.large)
                .fontDesign(.monospaced)
                .accessibilityIdentifier("appleAds.\(identifier)")
        }
    }

    private var footer: some View {
        HStack(spacing: Spacing.small) {
            Text("The key stays on this Mac.", comment: "kind:note · Connect Apple Ads, beside the buttons")
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("Cancel", role: .cancel) { dismiss() }
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("appleAds.cancel")
            Button {
                Task { await connect() }
            } label: {
                Text(isConnecting
                    ? String(localized: "Connecting…", comment: "kind:button · Connect Apple Ads, while it checks the IDs")
                    : String(localized: "Connect", comment: "kind:button"))
            }
            .primaryButton(isDefault: true)
            .disabled(!ids.isComplete || isConnecting)
            .accessibilityIdentifier("appleAds.connectButton")
        }
        .buttonBorderShape(.capsule)
        .padding(Spacing.large)
    }

    private func copyKey() {
        guard let publicKey else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(publicKey, forType: .string)
        isCopied = true
        AccessibilityNotification.Announcement(String(localized: "Copied", comment: "kind:button · Connect Apple Ads, after Copy Public Key")).post()
    }

    private func connect() async {
        isConnecting = true
        error = nil
        defer { isConnecting = false }
        do throws(AppleAdsError) {
            try await store.connect(ids)
            dismiss()
        } catch let refusal {
            error = refusal
            AccessibilityNotification.Announcement(refusal.copy.summary).post()
        }
    }
}
