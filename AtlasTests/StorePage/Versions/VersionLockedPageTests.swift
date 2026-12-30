//
//  VersionLockedPageTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Suggest Texts and Translate while Apple has the version: the page goes
/// to Next Version and says why nothing starts.
@MainActor
@Suite("Store Page · asked while Apple has the version")
struct VersionLockedPageTests {
    private func page(_ state: ListingVersionState) async -> StorePageViewModel {
        let next = StorePageVersion(id: "v2", listingVersion: ListingVersion("2.0", state: state), platform: "IOS")
        var editable = StorePageContentFixtures.content(version: next, ids: StorePageContentFixtures.ids)
        editable.versions = [next, StorePageContentFixtures.liveVersion]
        var live = StorePageContentFixtures.live
        live.versions = editable.versions
        let model = StorePageViewModel(app: StorePageContentFixtures.app, services: FakeStorePageServices(contents: [editable, live]), queue: ChangeQueue())
        await model.load()
        model.tab = .live
        return model
    }

    @Test func translateSaysWhyInsteadOfOpening() async {
        let model = await page(.inReview)
        model.presentTranslate()
        #expect(model.tab == .next)
        #expect(model.sheet == nil)
        #expect(model.toast?.text == "Apple has version 2.0. To change it, cancel the submission first.")
    }

    @Test func suggestTextsSaysWhyInsteadOfAsking() async {
        let model = await page(.waitingForReview)
        model.handle(.askForSuggestions(.storePage))
        #expect(model.tab == .next)
        #expect(!model.requestsAsk)
        #expect(model.toast?.text == "Apple has version 2.0. To change it, cancel the submission first.")
    }

    @Test func fromTheAppStoreTabTheyGoToTheNextVersion() async {
        let model = await page(.prepareForSubmission)
        model.handle(.askForSuggestions(.storePage))
        #expect(model.tab == .next)
        #expect(model.requestsAsk)
        #expect(model.toast == nil)
    }
}
