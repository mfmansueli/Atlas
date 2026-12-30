//
//  LinksAndKeywordsSection.swift
//  Atlas
//

import SwiftUI

/// Settings → Accounts → "Links and keywords" (README-DS §18): the number
/// campaign links carry, and what Atlas reads outside App Store Connect with
/// a key of its own.
struct LinksAndKeywordsSection: View {
    let session: AppSession

    var body: some View {
        Section {
            ProviderNumberSettingsRow(session: session)
            AppleAdsSettingsRow()
        } header: {
            Text("Links and keywords", comment: "kind:section-title · Settings, Accounts")
        }
    }
}
