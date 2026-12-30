//
//  CampaignLinksModel.swift
//  Atlas
//

import AppKit
import Foundation
import Observation

/// One app's campaign links as the screens show them: Analytics → Links,
/// and a product page's own campaign link. Copying puts an address on the
/// clipboard; nothing here talks to Apple but reading the product pages.
@MainActor
@Observable
final class CampaignLinksModel {
    enum PagesState: Hashable {
        case unread
        case reading
        case read
        case failed
    }

    let app: StoreApp
    @ObservationIgnored let store: CampaignLinkStore
    /// Whose provider number the links carry; nil without a key.
    var account: CampaignLinkAccount?
    /// Numbers from App Store Connect the provider field refuses.
    var vendorNumber: String?
    private(set) var pages: [CampaignLinkPageOption] = []
    private(set) var pagesState = PagesState.unread
    /// The New Link sheet, while it's open.
    var newLink: NewCampaignLink?
    @ObservationIgnored var readPages: (@MainActor () async throws -> [ProductPage])?
    @ObservationIgnored var copyText: @MainActor (String) -> Void = CampaignLinksModel.copyToClipboard

    init(app: StoreApp, store: CampaignLinkStore = .shared, account: CampaignLinkAccount? = nil) {
        self.app = app
        self.store = store
        self.account = account
    }

    var links: AppCampaignLinks { store.links(for: app.id) }
    var providerNumber: String? { store.providerNumber(for: account) }

    /// Reads `text` as the provider number's field shows it.
    func reading(_ text: String) -> ProviderNumberReading {
        ProviderNumberReading.read(text, appIDs: [app.id], vendorNumber: vendorNumber)
    }

    func saveProviderNumber(_ number: String) {
        guard let account else { return }
        store.setProviderNumber(number, for: account)
    }

    // MARK: - Product pages

    /// Reads the pages a link can open, once; again after a failure.
    func loadPages() async {
        guard let readPages, pagesState == .unread || pagesState == .failed else { return }
        pagesState = .reading
        do {
            pages = try await readPages().compactMap { CampaignLinkPageOption($0) }
            pagesState = .read
        } catch {
            // Closed while reading: the next opening reads them.
            pagesState = Task.isCancelled ? .unread : .failed
        }
    }

    /// The pages known already, from the Product Pages section.
    func setPages(_ pages: [ProductPage]) {
        self.pages = pages.compactMap { CampaignLinkPageOption($0) }
        pagesState = .read
    }

    // MARK: - Making and copying

    /// Opens New Link, for a page or for a suggestion.
    func startNewLink(page: CampaignLinkPage? = nil, suggestion: CampaignLinkSuggestion? = nil) {
        newLink = NewCampaignLink(links: self, page: suggestion?.page ?? page, suggestion: suggestion)
    }

    @discardableResult
    func copy(_ url: URL?) -> Bool {
        guard let url else { return false }
        copyText(url.absoluteString)
        return true
    }

    private static func copyToClipboard(_ text: String) {
        #if DEBUG
        // A test run or a scene never touches the person's clipboard.
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return }
        #endif
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
