//
//  NewCampaignLinkPagePicker.swift
//  Atlas
//

import SwiftUI

/// "Opens" in New Link: the app's own page or one of its product pages,
/// with what people see there.
struct NewCampaignLinkPagePicker: View {
    @Bindable var link: NewCampaignLink

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text("Opens", comment: "kind:label · New campaign link sheet: the page the link opens")
                .atlasTextStyle(.headline)
                .accessibilityHidden(true)
            Picker(String(localized: "Opens", comment: "kind:label · New campaign link sheet: the page the link opens"), selection: selection) {
                Text(CampaignLinksReport.defaultPageTitle(link.links.app)).tag(CampaignLinkPage.ID?.none)
                if !link.pages.isEmpty {
                    Divider()
                    ForEach(link.pages) { option in
                        Text(verbatim: option.page.name).tag(CampaignLinkPage.ID?.some(option.id))
                    }
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .fixedSize()
            // One name, one link: an existing link keeps its page.
            .disabled(link.existing != nil)
            .accessibilityIdentifier("links.new.page")
            if let caption {
                Text(caption)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(2)
                    .accessibilityIdentifier("links.new.page.caption")
            }
        }
    }

    private var selection: Binding<CampaignLinkPage.ID?> {
        Binding(get: { link.page?.id }, set: { link.pageID = $0 })
    }

    private var caption: String? {
        if let page = link.page {
            return link.isPageLive
                ? String(localized: "A product page of yours. People see its screenshots and texts.", comment: "kind:hint · New campaign link, under Opens")
                : String(
                    localized: "“\(page.name)” isn’t on the App Store. Until it is, the link opens the default page.",
                    comment: "kind:hint · New campaign link, under Opens"
                )
        }
        switch link.links.pagesState {
        case .reading: return String(localized: "Reading your product pages…", comment: "kind:status · New campaign link, under Opens")
        case .failed: return String(localized: "Your product pages couldn’t be read. Open this again to retry.", comment: "kind:error · New campaign link")
        case .unread, .read: return nil
        }
    }
}
