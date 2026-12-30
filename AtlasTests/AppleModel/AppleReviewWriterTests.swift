//
//  AppleReviewWriterTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple's model on the reviews: a draft for each that needs one, in the
/// languages it writes, never over an assistant's.
@MainActor
@Suite("Apple's review replies")
struct AppleReviewWriterTests {
    private let app = ReviewsTestData.app
    private let now = ReviewsTestData.now

    private func writer(_ model: DebugAppleTextModel, isPro: Bool = true, chosen: Bool = true) -> AppleReviewWriter {
        let center = AppleModelCenter(model: model)
        center.isChosen = chosen
        let autoReply = AutoReplyCenter()
        autoReply.now = { now }
        autoReply.isPro = { isPro }
        let writer = AppleReviewWriter(center: center, autoReply: autoReply)
        writer.now = { now }
        return writer
    }

    @Test func itDraftsForReviewsThatNeedAReply() async throws {
        let model = DebugAppleTextModel(state: .ready)
        let store = ReviewsTestData.store()
        await writer(model).write(app: app, store: store)
        let suggestions = store.archive(for: app.id).suggestions
        #expect(suggestions["fr1"] == nil, "Already answered")
        #expect(try #require(suggestions["de1"]).source == AppleModelSource.client)
        #expect(!model.asked.contains("fr1"))
        // Written once: the next pass has nothing left to ask.
        let asked = model.asked.count
        await writer(model).write(app: app, store: store)
        #expect(model.asked.count == asked)
    }

    @Test func aLanguageItDoesntWriteIsLeftOutAndSaid() async throws {
        let model = DebugAppleTextModel(state: .ready, leavesOut: ["ja"])
        let store = ReviewsTestData.store()
        let writer = writer(model)
        await writer.write(app: app, store: store)
        #expect(store.archive(for: app.id).suggestions["jp1"] == nil)
        #expect(!model.asked.contains("jp1"))
        let review = try #require(store.archive(for: app.id).review(id: "jp1"))
        #expect(try #require(writer.line(for: review, appID: app.id)).contains("doesn’t write in"))
    }

    @Test func anAssistantsReplyStays() async {
        let store = ReviewsTestData.store()
        store.add([ReviewsTestData.suggestion("de1")], for: app.id)
        await writer(DebugAppleTextModel(state: .ready)).write(app: app, store: store)
        #expect(store.archive(for: app.id).suggestions["de1"]?.source == "Claude Code")
    }

    @Test func withoutTheChoiceOrProItWritesNothing() async {
        for (isPro, chosen) in [(true, false), (false, true)] {
            let model = DebugAppleTextModel(state: .ready)
            let store = ReviewsTestData.store()
            await writer(model, isPro: isPro, chosen: chosen).write(app: app, store: store)
            #expect(model.asked.isEmpty)
            #expect(store.archive(for: app.id).suggestions.isEmpty)
        }
    }

    @Test func whileItGetsReadyTheRowsWait() async throws {
        let model = DebugAppleTextModel(state: .gettingReady)
        let store = ReviewsTestData.store()
        let writer = writer(model)
        await writer.write(app: app, store: store)
        #expect(model.asked.isEmpty)
        let review = try #require(store.archive(for: app.id).review(id: "de1"))
        #expect(writer.line(for: review, appID: app.id) == "Waiting for Apple’s model")
    }

    @Test func aReplyThatBreaksARuleIsntSuggested() {
        #expect(AppleReviewWriter.isUsable("Thank you for writing. We’re looking into it."))
        #expect(!AppleReviewWriter.isUsable(""))
        #expect(!AppleReviewWriter.isUsable(String(repeating: "a", count: ReviewText.replyLimit + 1)))
        #expect(AppleReviewWriter.signed("Thank you.", by: "Sam") == "Thank you.\n— Sam")
        #expect(AppleReviewWriter.signed(" Thank you. ", by: "") == "Thank you.")
    }

    /// Only reviews it was given, at least two each, one group per review.
    @Test func groupsKeepOnlyRealReviews() {
        let reviews = ReviewsTestData.reviews
        let themes = AppleReviewWriter.themes(from: [
            AppleThemeDraft(title: "Sync", note: "It stopped.", reviewIndices: [0, 1, 1, 99]),
            AppleThemeDraft(title: "Prices", note: "", reviewIndices: [1, 2]),
            AppleThemeDraft(title: " ", note: "", reviewIndices: [3, 4]),
        ], reviews: reviews)
        #expect(themes.map(\.title) == ["Sync"], "The second has one review left, the third no name")
        #expect(themes.first?.reviewIDs == ["de1", "de2"])
        #expect(themes.first?.source == AppleModelSource.client)
    }

    @Test func anAssistantsGroupsStay() async {
        let model = DebugAppleTextModel(state: .ready)
        model.themes = [AppleThemeDraft(title: "Sync", note: "", reviewIndices: [0, 1])]
        let store = ReviewsTestData.store()
        store.setThemes([ReviewsTestData.sync], for: app.id)
        await writer(model).write(app: app, store: store)
        #expect(store.archive(for: app.id).themes == [ReviewsTestData.sync])
    }
}
