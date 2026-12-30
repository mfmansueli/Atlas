//
//  AnalyticsLinksView.swift
//  Atlas
//

import SwiftUI

/// Analytics → Links (board 109, README-DS §23): the account's provider
/// number the first time, then the campaign links with the first downloads
/// each one brought. New Link… is in the toolbar.
struct AnalyticsLinksView: View {
    @Bindable var viewModel: AnalyticsViewModel

    var body: some View {
        let links = viewModel.links
        let report = viewModel.linksReport
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                ForEach(links.links.suggestions) { suggestion in
                    CampaignLinkSuggestionLine(suggestion: suggestion, defaultPage: CampaignLinksReport.defaultPageTitle(links.app)) {
                        viewModel.dismissLinkSuggestion(suggestion)
                    } onMake: {
                        links.startNewLink(suggestion: suggestion)
                    }
                }
                if links.providerNumber == nil {
                    ProviderNumberCard(links: links, text: viewModel.providerDraft)
                }
                if !report.rows.isEmpty {
                    CampaignLinksCard(report: report, onCopy: viewModel.copyLink, onRemove: viewModel.removeLink)
                    if let note = report.note { CampaignLinksNoteCard(note: note) }
                } else if links.providerNumber != nil, links.links.suggestions.isEmpty {
                    empty
                }
            }
            .padding(.bottom, Spacing.xLarge)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .leavesChatRoom()
        .accessibilityIdentifier("analytics.links")
        .task { await links.loadPages() }
        .sheet(item: Binding(get: { links.newLink }, set: { links.newLink = $0 })) { link in
            NewCampaignLinkSheet(link: link, onCopied: viewModel.linkWasMade)
        }
    }

    private var empty: some View {
        EmptyStateView(
            String(localized: "No links yet", comment: "kind:empty-state · Analytics, Links"),
            systemImage: AnalyticsTab.links.systemImage,
            text: String(
                localized: "Make one for each place you share \(viewModel.app.name): a newsletter, a post, a podcast. New Link… is at the top.",
                comment: "kind:empty-state · Analytics, Links"
            ),
            size: .inline
        )
        .accessibilityIdentifier("analytics.links.empty")
    }
}
