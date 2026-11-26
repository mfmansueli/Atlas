//
//  StoreArtworkCopyPlanTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Copy to N Languages: new where nothing is live, replaced where
/// something is, only the checked places, never onto the source; and the
/// toast.
@Suite("Header and Search: what a copy writes")
struct StoreArtworkCopyPlanTests {
    private let locales: [StoreLocale] = [.englishUS, .german, .french, .italian]

    private func draft(checking codes: [String], places: Set<StoreArtworkPlace> = [.header, .search]) -> StoreArtworkCopyDraft {
        var draft = StoreArtworkCopyDraft.make(source: .englishUS, locales: locales) { _, code in code == "en-US" }
        for language in draft.languages where language.isChecked != codes.contains(language.id) {
            draft.toggle(language: language.id)
        }
        for place in StoreArtworkPlace.allCases where draft.isChecked(place) != places.contains(place) {
            draft.toggle(place)
        }
        return draft
    }

    @Test func newWhereNothingIsLiveReplacedWhereSomethingIs() {
        let plan = StoreArtworkCopyPlan(draft: draft(checking: ["de-DE", "fr-FR"])) { place, code in
            code == "de-DE" && place == .header
        }
        #expect(plan.state(.header, locale: "de-DE") == .replaced)
        #expect(plan.state(.search, locale: "de-DE") == .new)
        #expect(plan.state(.header, locale: "fr-FR") == .new)
        #expect(plan.state(.search, locale: "fr-FR") == .new)
        #expect(plan.state(.header, locale: "it") == nil, "Italian isn't checked")
        #expect(plan.locales == ["de-DE", "fr-FR"])
    }

    @Test func onlyTheCheckedPlacesAreCopied() {
        let plan = StoreArtworkCopyPlan(draft: draft(checking: ["fr-FR"], places: [.search])) { _, _ in false }
        #expect(plan.entries.map(\.place) == [.search])
        #expect(plan.state(.header, locale: "fr-FR") == nil)
    }

    @Test func placesWithoutASourceFileAreLeftOut() {
        let plan = StoreArtworkCopyPlan(draft: draft(checking: ["fr-FR", "it"]), places: [.header]) { _, _ in false }
        #expect(plan.entries.allSatisfy { $0.place == .header })
        #expect(plan.entries.count == 2)
    }

    @Test func theSourceNeverCopiesOntoItself() {
        let plan = StoreArtworkCopyPlan(draft: draft(checking: ["de-DE", "fr-FR", "it"])) { _, _ in true }
        #expect(!plan.locales.contains("en-US"))
        #expect(plan.entries.allSatisfy { $0.state == .replaced })
    }

    @Test func theToastCountsTheLanguages() {
        let three = StoreArtworkCopyPlan(draft: draft(checking: ["de-DE", "fr-FR", "it"])) { _, _ in false }
        #expect(three.toast == "Copied the English (U.S.) artwork to 3 languages. It’s in Review & Push.")
        #expect(three.flightLabel == "Artwork in 3 languages")
        let one = StoreArtworkCopyPlan(draft: draft(checking: ["it"])) { _, _ in false }
        #expect(one.toast == "Copied the English (U.S.) artwork to 1 language. It’s in Review & Push.")
        let none = StoreArtworkCopyPlan(draft: draft(checking: [])) { _, _ in false }
        #expect(none.isEmpty)
    }
}
#endif
