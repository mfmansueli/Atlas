//
//  AppleAdsSettingsRow.swift
//  Atlas
//

import SwiftUI

/// Settings → Accounts → Apple Ads: whether Check Words can read the
/// popularity score, with which account, and Change… and Disconnect.
struct AppleAdsSettingsRow: View {
    @Environment(AppleAdsStore.self) private var store: AppleAdsStore?
    @State private var isConnecting = false
    @State private var asksToDisconnect = false

    var body: some View {
        if let store {
            row(store)
                .onAppear { store.load() }
                .sheet(isPresented: $isConnecting) { ConnectAppleAdsSheet(store: store) }
                .confirmationDialog(
                    Text("Disconnect Apple Ads?", comment: "kind:title · Settings → Accounts"), isPresented: $asksToDisconnect
                ) {
                    Button(role: .destructive, action: store.disconnect) {
                        Text("Disconnect", comment: "kind:button · Settings → Accounts, Apple Ads")
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text(
                        "This deletes the key and the three IDs from this Mac. Your words stay. Delete the user in Apple Ads too.",
                        comment: "kind:confirmation · Settings → Accounts, Apple Ads"
                    )
                }
        }
    }

    private func row(_ store: AppleAdsStore) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            LabeledContent {
                HStack(spacing: Spacing.small) {
                    if store.isConnected {
                        Button { isConnecting = true } label: { Text("Change…", comment: "kind:button · Settings → Accounts, Apple Ads") }
                            .accessibilityIdentifier("settings.appleAds.change")
                        Button { asksToDisconnect = true } label: { Text("Disconnect", comment: "kind:button · Settings → Accounts, Apple Ads") }
                            .accessibilityIdentifier("settings.appleAds.disconnect")
                    } else {
                        Button { isConnecting = true } label: { Text("Connect…", comment: "kind:button · Settings → Accounts, Apple Ads") }
                            .accessibilityIdentifier("settings.appleAds.connect")
                    }
                }
                .fixedSize()
            } label: {
                SettingsRowLabel(title: "Apple Ads", caption: caption(store))
            }
            if let problem = store.problem {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                    InlineMessage.warning(problem.connectedCopy.summary)
                    if let details = problem.connectedCopy.details { AppleAdsDetailsButton(details: details) }
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("settings.appleAds.problem")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("settings.appleAds")
    }

    private func caption(_ store: AppleAdsStore) -> String {
        guard let connection = store.connection else {
            return String(
                localized: "Not connected. Adds Apple’s popularity score to Check Words.",
                comment: "kind:description · Settings → Accounts, Apple Ads"
            )
        }
        return store.problem?.needsNewConnection != true
            ? String(
                localized: "Connected to \(connection.account.name). Only reads the popularity score.",
                comment: "kind:description · Settings → Accounts, Apple Ads"
            )
            : String(localized: "\(connection.account.name) needs a new connection.", comment: "kind:description · Settings → Accounts, Apple Ads")
    }
}
