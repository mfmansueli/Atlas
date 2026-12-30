//
//  StorePageViewModel+AppStore.swift
//  Atlas
//

import Foundation

// The next version beside the one on the App Store: what differs, field by
// field, and putting the live text back.
extension StorePageViewModel {
    // MARK: - Starting

    /// Edit for 1.4: starts the next version and shows it. App Store Connect
    /// isn't asked for anything, and nothing is in Review & Push until
    /// something is written.
    func startNextVersion() {
        versions.startNextVersion(for: app.id, platform: pages?.platform)
        tab = .next
        rebuild()
    }

    /// Another number for the next version, while App Store Connect doesn't
    /// have it. Returns why it wouldn't take that one, or nil when it
    /// changed; what's written stays.
    @discardableResult
    func changeNextNumber(to versionString: String) -> NewAppVersionProblem? {
        let problem = versions.changeNextNumber(for: app.id, platform: pages?.platform, to: versionString)
        if problem == nil { rebuild() }
        return problem
    }

    /// Gives up the next version and everything written for it.
    func discardNextVersion() {
        versions.discardNextVersion(for: app.id, platform: pages?.platform)
        rebuild()
    }

    // MARK: - What differs

    /// What the App Store says in the field now, to show under a changed
    /// one ("On the App Store: …") and for What's New ("In 1.3: …"). Nil
    /// before the first version is out.
    func liveText(_ field: ListingField, in locale: StoreLocale) -> String? {
        guard let content = live?.content else { return nil }
        return content.texts[locale]?[field] ?? ""
    }

    /// Whether the next version says something else than the App Store, from
    /// here or already in App Store Connect. What's New is new in every
    /// version, so it counts once it's written.
    func differsFromLive(_ field: ListingField, in locale: StoreLocale) -> Bool {
        guard let nextListing, nextListing.applies(field), let liveText = liveText(field, in: locale) else { return false }
        let value = nextListing.value(field, in: locale)
        return field == .whatsNew ? !value.isEmpty : value != liveText
    }

    /// The fields of `locale` the next version changes.
    func changedFields(in locale: StoreLocale) -> [ListingField] {
        (nextListing?.fields ?? []).filter { differsFromLive($0, in: locale) }
    }

    /// How many texts the next version changes, in every language: "1.4 ·
    /// 3 changes". Before the first version is out there's nothing to
    /// compare with, so what isn't pushed counts.
    var nextChangeCount: Int {
        guard let nextListing else { return 0 }
        guard live != nil else { return nextListing.pendingChanges.count }
        return nextListing.locales.reduce(0) { $0 + changedFields(in: $1).count }
    }

    /// The live version's Promotional Text waits in Review & Push.
    var hasLiveChanges: Bool { live?.listing.pendingChanges.isEmpty == false }

    // MARK: - Undo

    /// Whether Undo has something to put back in the field on the shown tab.
    func canUndoChange(_ field: ListingField, in locale: StoreLocale) -> Bool {
        guard canEdit(field, in: locale) else { return false }
        return tab == .live ? draft(field, in: locale).isPending : differsFromLive(field, in: locale) || draft(field, in: locale).isPending
    }

    /// Undo under a changed field: it says again what the App Store says
    /// (What's New is empty again), and the suggestion the text came from,
    /// if it did, is open again. On the App Store tab it's the Promotional
    /// Text people see.
    func undoChange(_ field: ListingField, in locale: StoreLocale) {
        guard canUndoChange(field, in: locale), var edited = listing else { return }
        let tab = tab
        let liveDraft = live?.listing.draft(field, in: locale)
        edited.update(field, in: locale) { draft in
            guard tab == .next, let liveDraft else { return draft.discard() }
            // Written here, What's New goes back to App Store Connect's; one
            // that's there already is cleared.
            let text = field == .whatsNew ? (draft.isPending ? draft.remote : "") : liveDraft.remote
            if text == draft.remote {
                draft.discard()
            } else if liveDraft.isMachineTranslated, liveDraft.remote == text {
                draft.acceptMachineTranslation(text)
            } else {
                draft.edit(text)
            }
        }
        if tab == .next { _ = suggestions.undoAcceptance(of: .storePage(locale, field), appID: app.id) }
        commit(edited, replacing: [ListingFieldKey(locale, field)], on: tab)
    }
}
