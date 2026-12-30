//
//  ProductPageCampaignLinkButton.swift
//  Atlas
//

import SwiftUI

/// "Make a Campaign Link…" under a product page's own link (board 109): the
/// same page with a name on it, so Analytics → Links can tell which place
/// brought people. Opens New Link with the page chosen.
struct ProductPageCampaignLinkButton: View {
    let viewModel: ProductPagesViewModel
    let page: ProductPage

    @State private var links: CampaignLinksModel?
    @Environment(AppSession.self) private var session: AppSession?
    @Environment(AnalyticsStore.self) private var analytics: AnalyticsStore?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Text("To see how many people a place brings, give it a link of its own.", comment: "kind:hint · Product page, under its link")
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(String(localized: "Make a Campaign Link…", comment: "kind:button · Product page, under its link"), action: start)
                .controlSize(.regular)
                .accessibilityIdentifier("pages.link.campaign")
        }
        .sheet(item: Binding(get: { links?.newLink }, set: { links?.newLink = $0 })) { link in
            NewCampaignLinkSheet(link: link) { _ in
                viewModel.toast = ToastMessage(text: String(localized: "Link copied. It’s in Analytics → Links.", comment: "kind:toast · Campaign links"))
            }
        }
    }

    private func start() {
        let links = CampaignLinksModel(app: viewModel.app, account: session?.campaignLinkAccount)
        links.vendorNumber = analytics?.settings.vendorNumber
        links.setPages(viewModel.state.value?.pages ?? [page])
        links.startNewLink(page: CampaignLinkPage(id: page.id, name: page.name))
        self.links = links
    }
}
