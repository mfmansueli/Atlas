//
//  AppLinksRow.swift
//  Atlas
//

import SwiftUI

/// Atlas's own pages on the web, as links: the privacy policy, which has to
/// be easy to find inside the app (App Review guideline 5.1.1), and
/// support. In Settings → Privacy & Data and on Help's home.
struct AppLinksRow: View {
    var identifier: String
    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(spacing: Spacing.large) {
            if let privacy = ProLinks.privacyPolicy {
                link(String(localized: "Privacy Policy", comment: "kind:link · opens Atlas’s privacy policy"), url: privacy, id: "privacyPolicy")
            }
            if let support = HelpSupport.supportPage {
                link(String(localized: "Support Page", comment: "kind:link · opens Atlas’s support page"), url: support, id: "supportPage")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    private func link(_ title: String, url: URL, id: String) -> some View {
        Button(title) { openURL(url) }
            .buttonStyle(.link)
            .atlasTextStyle(.body)
            .help(url.absoluteString)
            .accessibilityAddTraits(.isLink)
            .accessibilityIdentifier("\(identifier).\(id)")
    }
}

#Preview {
    AppLinksRow(identifier: "preview")
        .padding()
}
