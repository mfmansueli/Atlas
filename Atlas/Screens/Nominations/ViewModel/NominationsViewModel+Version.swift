//
//  NominationsViewModel+Version.swift
//  Atlas
//

import Foundation

extension NominationsViewModel {
    /// The version a nomination is about is the next one every page shows:
    /// App Store Connect's, or the one started on this Mac with the What's
    /// New written for it. Without a next version there's none.
    func followVersions() {
        guard let versions, let page = context.storePage, let shown = versions.context(for: app.id) else { return }
        guard shown.isNextStarted else {
            context.version = nil
            return
        }
        let content = shown.next.local?.storePageContent(from: page) ?? page
        let isItsPage = shown.next.local != nil || content.version.id == shown.next.apple?.id
        let listing = ReviewRiskFactsLoader.queuedListing(content: content, changes: queue.changes(for: app.id), appID: app.id)
        context.version = NominationContext.Version(
            versionString: shown.nextNumber,
            isFirstVersion: shown.isFirstVersion,
            whatsNew: isItsPage && listing.applies(.whatsNew) ? listing.draft(.whatsNew, in: content.primaryLocale).local : ""
        )
    }
}
