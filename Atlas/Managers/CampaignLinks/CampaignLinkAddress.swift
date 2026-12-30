//
//  CampaignLinkAddress.swift
//  Atlas
//

import Foundation

/// A campaign link's address, as Apple documents it:
/// `https://apps.apple.com/app/apple-store/id<app>?pt=<provider>&ct=<name>&mt=8`,
/// with `ppid` first when it opens a custom product page. Apple documents
/// `ppid` and `ct` on separate pages and says nothing about both in one link.
enum CampaignLinkAddress {
    /// What stands in for a name or number that isn't there yet.
    static let placeholder = "…"

    /// The link to use; nil without a name or a provider number.
    static func url(appID: StoreApp.ID, provider: String?, name: String, pageID: String? = nil) -> URL? {
        let name = CampaignLinkName.cleaned(name)
        guard let provider, !provider.isEmpty, !name.isEmpty, CampaignLinkName.refused(in: name) == nil else { return nil }
        return URL(string: text(appID: appID, provider: provider, name: name, pageID: pageID))
    }

    /// The link as it changes while the person types, with "…" for what's
    /// missing.
    static func text(appID: StoreApp.ID, provider: String?, name: String, pageID: String? = nil) -> String {
        let name = CampaignLinkName.cleaned(name)
        var parts: [String] = []
        if let pageID { parts.append("ppid=\(encoded(pageID))") }
        parts.append("pt=\(provider.flatMap { $0.isEmpty ? nil : $0 } ?? placeholder)")
        parts.append("ct=\(name.isEmpty ? placeholder : encoded(name))")
        parts.append("mt=8")
        return "https://apps.apple.com/app/apple-store/id\(appID)?" + parts.joined(separator: "&")
    }

    /// Every sign but the ones that mean nothing in an address: "&", "#",
    /// "+" and "=" in a name would cut the link short or change it.
    static func encoded(_ text: String) -> String {
        text.addingPercentEncoding(withAllowedCharacters: unreserved) ?? text
    }

    private static let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
}
