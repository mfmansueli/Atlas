//
//  NewCampaignLink.swift
//  Atlas
//

import Foundation
import Observation

/// What the New Link sheet holds: the name, the page it opens and, the
/// first time, the account's provider number. A name that's taken opens the
/// link that has it: one name, one link.
@MainActor
@Observable
final class NewCampaignLink: Identifiable {
    let links: CampaignLinksModel
    var name: String
    /// nil opens the app's own page.
    var pageID: CampaignLinkPage.ID?
    /// The provider number's field, shown when the account has none yet.
    var providerText = ""
    let asksProviderNumber: Bool
    let suggestion: CampaignLinkSuggestion?
    /// The page the sheet was opened for, before the pages are read.
    private let startingPage: CampaignLinkPage?

    init(links: CampaignLinksModel, page: CampaignLinkPage? = nil, suggestion: CampaignLinkSuggestion? = nil) {
        self.links = links
        self.suggestion = suggestion
        startingPage = page
        pageID = page?.id
        name = CampaignLinkName.cleaned(suggestion?.name ?? "")
        asksProviderNumber = links.providerNumber == nil
    }

    // MARK: - Reading

    /// The pages of the pop-up; the one it was opened for is always there.
    var pages: [CampaignLinkPageOption] {
        guard let startingPage, !links.pages.contains(where: { $0.id == startingPage.id }) else { return links.pages }
        return [CampaignLinkPageOption(page: startingPage)] + links.pages
    }

    /// The link that has this name already.
    var existing: CampaignLink? {
        links.links.link(named: name)
    }

    /// What the link opens: the existing link's page never changes.
    var page: CampaignLinkPage? {
        if let existing { return existing.page }
        return pages.first { $0.id == pageID }?.page
    }

    var isPageLive: Bool {
        guard let page else { return true }
        return pages.first { $0.id == page.id }?.isLive ?? true
    }

    var providerReading: ProviderNumberReading { links.reading(providerText) }
    var provider: String? { links.providerNumber ?? providerReading.number }
    var problem: String? { CampaignLinkName.problem(name) }

    /// "19 / 30".
    var counter: String { "\(CampaignLinkName.typed(name).count) / \(CampaignLinkName.limit)" }

    var addressText: String {
        CampaignLinkAddress.text(appID: links.app.id, provider: provider, name: existing?.name ?? name, pageID: page?.id)
    }

    var url: URL? {
        CampaignLinkAddress.url(appID: links.app.id, provider: provider, name: existing?.name ?? name, pageID: page?.id)
    }

    // MARK: - Copy Link

    /// Keeps the link (and the number, the first time) and copies its
    /// address. False when something is still missing.
    func copyLink() -> Bool {
        guard let url else { return false }
        if links.providerNumber == nil, let provider { links.saveProviderNumber(provider) }
        links.store.add(name: name, page: page, for: links.app)
        if let suggestion { links.store.removeSuggestion(suggestion.id, for: links.app.id) }
        return links.copy(url)
    }
}
