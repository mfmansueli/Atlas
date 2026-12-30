//
//  StorePageLivePromotionalTextTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Promotional Text of the version on the App Store: the one text Apple
/// lets change there, as a change of its own that needs no new version.
@MainActor
@Suite("Store Page live promotional text")
struct StorePageLivePromotionalTextTests {
    private let queue = ChangeQueue()
    private let changeID = StorePageContentFixtures.changeID(.englishUS, .promotionalText, versionID: "v19")

    private func makeModel(_ contents: [StorePageContent] = [StorePageContentFixtures.liveOnly]) async -> StorePageViewModel {
        let model = StorePageViewModel(app: StorePageContentFixtures.app, services: FakeStorePageServices(contents: contents), queue: queue)
        await model.load()
        model.tab = .live
        return model
    }

    @Test func itGoesToTheLiveVersionsLocalization() async throws {
        let model = await makeModel()
        model.edit(.promotionalText, in: .englishUS, to: "New today.")
        #expect(queue.changes.count == 1)
        let change = try #require(queue.change(id: changeID))
        #expect(change.group == "Store Page · English (U.S.) · On the App Store")
        #expect(change.requests.first?.method == .patch)
        #expect(change.requests.first?.path == "/v1/appStoreVersionLocalizations/vl19-en")
        #expect(StorePageWriteDocument.decode(change.requests.first?.body)?.attribute("promotionalText") == "New today.")
        #expect(change.oldValue == "Weekly Reflections are here.")
        #expect(change.conflictCheck?.expected == "Weekly Reflections are here.")
        #expect(!change.restoreRequests.isEmpty)
        #expect(change.dependsOn == nil)
        // No next version for it.
        #expect(queue.drafts.isEmpty)
        #expect(model.context?.stage == .notStarted)
        #expect(model.tab == .live)
        #expect(model.hasLiveChanges)
    }

    @Test func nothingElseChangesThere() async {
        let model = await makeModel([StorePageContentFixtures.editable, StorePageContentFixtures.live])
        for field in ListingField.allCases where field != .promotionalText {
            #expect(!model.canEdit(field, in: .englishUS))
            model.edit(field, in: .englishUS, to: "New")
        }
        #expect(queue.changes.isEmpty)
        #expect(model.canEdit(.promotionalText, in: .englishUS))
    }

    @Test func aLanguageThatIsntThereCantBeWritten() async {
        let model = await makeModel()
        #expect(!model.canEdit(.promotionalText, in: .french))
        model.edit(.promotionalText, in: .french, to: "Nouveau")
        #expect(queue.changes.isEmpty)
    }

    /// Each version has its own: the next one's is another change.
    @Test func bothVersionsKeepTheirOwn() async {
        let model = await makeModel([StorePageContentFixtures.editable, StorePageContentFixtures.live])
        model.edit(.promotionalText, in: .englishUS, to: "New today.")
        model.tab = .next
        #expect(model.value(.promotionalText, in: .englishUS) == "Weekly Reflections are here.")
        model.edit(.promotionalText, in: .englishUS, to: "With 2.0.")
        #expect(Set(queue.changes.map(\.id)) == [changeID, StorePageContentFixtures.changeID(.englishUS, .promotionalText)])
        model.tab = .live
        #expect(model.value(.promotionalText, in: .englishUS) == "New today.")
        // Editing it again leaves the next version's alone.
        model.edit(.promotionalText, in: .englishUS, to: "Weekly Reflections are here.")
        #expect(queue.changes.map(\.id) == [StorePageContentFixtures.changeID(.englishUS, .promotionalText)])
        #expect(!model.hasLiveChanges)
    }

    @Test func undoPutsBackWhatPeopleSee() async {
        let model = await makeModel()
        #expect(!model.canUndoChange(.promotionalText, in: .englishUS))
        model.edit(.promotionalText, in: .englishUS, to: "New today.")
        #expect(model.canUndoChange(.promotionalText, in: .englishUS))
        model.undoChange(.promotionalText, in: .englishUS)
        #expect(queue.changes.isEmpty)
        #expect(model.value(.promotionalText, in: .englishUS) == "Weekly Reflections are here.")
    }

    /// It can be pushed while Apple reviews the next version.
    @Test func itChangesDuringReview() async {
        let pages = StoreVersionFixtures.pages(.inReview)
        let model = await makeModel([pages.next, pages.live].compactMap(\.self))
        model.edit(.promotionalText, in: .englishUS, to: "New today.")
        #expect(queue.change(id: changeID)?.blockedReason == nil)
        #expect(queue.changes.count == 1)
    }
}
