//
//  AppPrivacyViewModel+URLs.swift
//  Atlas
//

import Foundation

// The Privacy URLs tab: App Store Connect's URLs with queued edits on top.
// Edits queue Review & Push changes; the Privacy Policy URL's are Store
// Page's own, so either page shows them.
extension AppPrivacyViewModel {
    func loadURLs() async {
        if urls.value == nil { urls = .loading }
        do {
            urls = try await .loaded(services.privacyURLs(for: app))
            // The User Privacy Choices URLs' suggestions can show now.
            owner?.refreshSuggestions()
        } catch {
            urls = .failed(String(localized: "Couldn’t load the privacy URLs."))
        }
    }

    /// Refresh: reloads the URLs once they were shown.
    func reloadURLsIfLoaded() async {
        guard urls.value != nil else { return }
        await loadURLs()
    }

    /// The URLs as the page shows them. The app info of a version on the App
    /// Store can't change, so they're the next version's, starting from the
    /// same values; their first change starts it.
    var shownURLs: PrivacyURLsContent? {
        guard let read = urls.value, !read.isEditable, let next = owner?.localNextVersion else { return urls.value }
        return next.privacyURLsContent(from: read)
    }

    /// The URLs with what's queued for this app laid on top.
    var urlsTable: PrivacyURLsTable? {
        shownURLs.map { PrivacyURLsTable(appID: app.id, content: $0, changes: queue.changes(for: app.id)) }
    }

    func setPolicyURL(_ locale: StoreLocale, to value: String) {
        guard let table = urlsTable else { return }
        let (id, change) = table.policyChange(locale, to: value)
        apply(change, id: id)
    }

    func setChoicesURL(_ locale: StoreLocale, to value: String) {
        guard let table = urlsTable else { return }
        let (id, change) = table.choicesChange(locale, to: value)
        apply(change, id: id)
    }

    func setTVPolicy(_ locale: StoreLocale, to value: String) {
        guard let table = urlsTable else { return }
        let (id, change) = table.tvPolicyChange(locale, to: value)
        apply(change, id: id)
    }

    /// "Fill Missing from English (U.S.)": empty Privacy Policy URLs take
    /// the primary locale's.
    func fillMissingPolicyURLs() {
        guard let table = urlsTable else { return }
        let primary = table.content.primaryLocale
        let source = table.policyURL(primary)
        guard !source.isEmpty else { return }
        let missing = table.missingPolicyLocales.filter { $0 != primary }
        for locale in missing {
            setPolicyURL(locale, to: source)
        }
        say(String(localized: "Filled \(missing.count) locales from \(primary.name). They wait in Review & Push."))
    }

    /// Languages of a tvOS app without the policy's text; 0 until the URLs
    /// were read.
    var missingTVPolicyCount: Int {
        urlsTable?.missingTVPolicyLocales.count ?? 0
    }

    /// "Privacy Policy URL 37 of 50 locales · User Privacy Choices URL 13 of 50".
    var urlsCoverageText: String? {
        guard let table = urlsTable else { return nil }
        let total = table.locales.count
        let urls = String(localized: "Privacy Policy URL \(table.policyCount) of \(total) locales · User Privacy Choices URL \(table.choicesCount) of \(total)")
        guard table.content.hasTVOS else { return urls }
        let policy = String(
            localized: "Apple TV Privacy Policy \(table.tvPolicyCount) of \(total)",
            comment: "kind:caption · Privacy URLs, how many languages have the policy’s text for tvOS"
        )
        return "\(urls) · \(policy)"
    }

    /// Queues or discards, keeping the queue's bookkeeping like the other
    /// App Information edits.
    private func apply(_ change: PendingChange?, id: String) {
        if let owner {
            owner.apply(change, id: id)
        } else if let change {
            queue.upsert(change)
        } else {
            queue.discard(id: id)
        }
    }
}
