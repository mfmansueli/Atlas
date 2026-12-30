//
//  ProviderNumberSettingsRow.swift
//  Atlas
//

import SwiftUI

/// Settings → Accounts → "Links and keywords" → Provider number (README-DS
/// §18 and §23): the number the campaign links of the account in use carry.
/// Asked for once in Analytics → Links; changed or cleared here.
struct ProviderNumberSettingsRow: View {
    let session: AppSession
    var store = CampaignLinkStore.shared
    @Environment(AnalyticsStore.self) private var analytics: AnalyticsStore?
    @State private var draft = ""
    @FocusState private var isEditing: Bool

    var body: some View {
        if let account = session.campaignLinkAccount {
            LabeledContent {
                TextField(String(localized: "Provider number", comment: "kind:label · Settings, Accounts"), text: $draft, prompt: Text(verbatim: "118834"))
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .font(.body.monospaced())
                    .multilineTextAlignment(.trailing)
                    .frame(width: Metrics.providerNumberField)
                    .focused($isEditing)
                    .onChange(of: draft) { _, text in keepPastedLink(text, for: account) }
                    .onChange(of: isEditing) { _, editing in
                        if !editing { keep(for: account) }
                    }
                    .onSubmit {
                        keep(for: account)
                        show(account)
                    }
                    .accessibilityIdentifier("settings.providerNumber")
            } label: {
                SettingsRowLabel(title: "Provider number · \(account.name)", caption: caption)
            }
            .onAppear { show(account) }
            .onDisappear {
                if isEditing { keep(for: account) }
            }
            .onChange(of: account) { _, account in show(account) }
            // Saved in Analytics → Links while Settings is open.
            .onChange(of: store.providerNumber(for: account)) {
                if !isEditing { show(account) }
            }
        }
    }

    private var reading: ProviderNumberReading { read(draft) }

    private func read(_ text: String) -> ProviderNumberReading {
        ProviderNumberReading.read(text, vendorNumber: analytics?.settings.vendorNumber)
    }

    private var caption: String {
        if case let .problem(message) = reading { return message }
        return String(localized: "Your campaign links use it, in every app.", comment: "kind:caption · Settings, Accounts, provider number")
    }

    /// A whole link is kept at once, and leaves only its number in the
    /// field. Typed digits wait for Return or for leaving the field: half a
    /// number would go into every link.
    private func keepPastedLink(_ text: String, for account: CampaignLinkAccount) {
        guard let number = read(text).number, number != text else { return }
        store.setProviderNumber(number, for: account)
        draft = number
    }

    /// Empty clears it; something that isn't a provider number changes
    /// nothing.
    private func keep(for account: CampaignLinkAccount) {
        if draft.trimmingCharacters(in: .whitespaces).isEmpty {
            store.setProviderNumber(nil, for: account)
        } else if let number = reading.number {
            store.setProviderNumber(number, for: account)
        }
    }

    private func show(_ account: CampaignLinkAccount) {
        draft = store.providerNumber(for: account) ?? ""
    }
}
