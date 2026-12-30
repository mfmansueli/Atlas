//
//  AccountsSalesSection.swift
//  Atlas
//

import SwiftUI

/// Settings → Accounts → "Sales and analytics": the vendor number
/// Analytics reads sales, trials and proceeds with, for the key in use,
/// off with the reason when its role can't read them, or Add a Team Key…
/// when it's the person's own key; and the way to the apps Atlas asks Apple
/// to make reports for.
struct AccountsSalesSection: View {
    let session: AppSession
    let onAddTeamKey: () -> Void
    @Environment(AnalyticsStore.self) private var analytics: AnalyticsStore?
    @State private var draft = ""

    var body: some View {
        Section {
            if let analytics, let credentials = session.credentials {
                if credentials.kind.canReadSales {
                    vendorRow(analytics, keyID: credentials.keyID)
                } else {
                    teamKeyRow(credentials)
                }
            }
            LabeledContent {
                Button("Open in Analytics") { AtlasLifecycle.shared.open(.currentSection(.analytics)) }
                    .accessibilityIdentifier("settings.openAnalytics")
            } label: {
                SettingsRowLabel(title: "Reports by app", caption: String(localized: "Which apps Atlas asks Apple to make reports for."))
            }
        } header: {
            Text("Sales and analytics")
        } footer: {
            Text("""
            Vendor number: App Store Connect → Payments and Financial Reports, under your team name. Removing a key removes \
            its apps from Atlas only.
            """)
            .font(.subheadline)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// An own key: Apple keeps sales for team keys, so there's nothing to
    /// type a vendor number for.
    private func teamKeyRow(_ credentials: AppStoreConnectCredentials) -> some View {
        LabeledContent {
            Button(NeedsTeamKeyCopy.addTeamKey, action: onAddTeamKey)
                .accessibilityIdentifier("settings.addTeamKey")
        } label: {
            SettingsRowLabel(
                title: "Vendor number · \(session.account(for: credentials).name)",
                caption: String(localized: "Needs a team key.", comment: "kind:description · Settings → Accounts, the vendor number with your own key")
            )
        }
    }

    private func vendorRow(_ analytics: AnalyticsStore, keyID: String) -> some View {
        let canRead = session.checks[keyID]?.salesAccess != .notAllowed
        let team = session.keys.first { $0.keyID == keyID }?.teamName ?? keyID
        return LabeledContent {
            TextField("Vendor number", text: $draft, prompt: Text(verbatim: "8XXXXXXX"))
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .frame(width: 140)
                .disabled(!canRead)
                .onSubmit { analytics.setVendorNumber(draft) }
                .onChange(of: draft) { analytics.setVendorNumber(draft) }
                .accessibilityIdentifier("settings.vendorNumber")
        } label: {
            SettingsRowLabel(
                title: "Vendor number · \(team)",
                caption: canRead
                    ? String(localized: "Sales readable with key \(keyID).")
                    : String(localized: "Needs a key with the Admin, Finance or Sales role.")
            )
        }
        .onAppear { draft = analytics.settings.vendorNumber }
    }
}
