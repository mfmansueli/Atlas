//
//  AnalyticsViewModel+Links.swift
//  Atlas
//

import Foundation

/// Analytics → Links (board 109). Copying, removing and dismissing are
/// level 1: a toast, with Undo where something can come back.
extension AnalyticsViewModel {
    /// The links with the days' numbers, from Apple's detailed reports.
    var linksReport: CampaignLinksReport {
        CampaignLinksReport.make(
            app: app, links: links.links, campaigns: campaigns, settled: dataset.settledThrough, provider: links.providerNumber,
            pages: links.pages.map(\.page)
        )
    }

    /// New Link… in the toolbar: only on Links, and only once the account
    /// has its provider number (before that the card asks for it).
    var newLinkActionState: WorkspacePageActionState {
        tab == .links && availability.showsStrip && links.providerNumber != nil ? .enabled : .hidden
    }

    func copyLink(_ row: CampaignLinkRow) {
        guard links.copy(row.url) else { return }
        showToast(String(localized: "Link copied.", comment: "kind:toast · Campaign links"))
    }

    /// Copy Link in the sheet: made and copied, or only copied again.
    func linkWasMade(isNew: Bool) {
        showToast(isNew
            ? String(localized: "Link copied. It’s in the list too.", comment: "kind:toast · Campaign links")
            : String(localized: "Link copied.", comment: "kind:toast · Campaign links"))
    }

    /// Takes a link off the list. The address is Apple's and goes on
    /// working, which the toast says.
    func removeLink(_ row: CampaignLinkRow) {
        let link = links.links.link(named: row.name)
        links.store.remove(named: row.name, for: app.id)
        showToast(String(localized: "“\(row.name)” is off the list. The link still works.", comment: "kind:toast · Campaign links")) { [weak self] in
            guard let self else { return }
            links.store.restore(link, named: row.name, for: app.id)
        }
    }

    func dismissLinkSuggestion(_ suggestion: CampaignLinkSuggestion) {
        links.store.removeSuggestion(suggestion.id, for: app.id)
        showToast(String(localized: "Dismissed “\(suggestion.name)”.", comment: "kind:toast · Campaign links")) { [weak self] in
            guard let self else { return }
            links.store.restoreSuggestion(suggestion, for: app.id)
        }
    }
}
