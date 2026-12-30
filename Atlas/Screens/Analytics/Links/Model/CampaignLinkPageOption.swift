//
//  CampaignLinkPageOption.swift
//  Atlas
//

import Foundation

/// A custom product page a campaign link can open.
struct CampaignLinkPageOption: Identifiable, Hashable, Sendable {
    var page: CampaignLinkPage
    /// Approved and visible: until then the link opens the default page.
    var isLive = true

    var id: CampaignLinkPage.ID { page.id }

    init(page: CampaignLinkPage, isLive: Bool = true) {
        self.page = page
        self.isLive = isLive
    }

    /// nil for a page that isn't in App Store Connect yet: Apple gives a
    /// page its ID with the first push.
    init?(_ page: ProductPage) {
        guard !page.isDraft, page.url != nil else { return nil }
        self.init(page: CampaignLinkPage(id: page.id, name: page.name), isLive: page.approved != nil && page.isVisible)
    }
}
