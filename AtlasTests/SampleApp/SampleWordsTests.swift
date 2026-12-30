//
//  SampleWordsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// After Submit in the Sample App, no sentence says Apple has something.
@MainActor
@Suite("Sample App · words", .sampleStage)
struct SampleWordsTests {
    typealias PageID = SampleProductPagesData.PageID

    private func model(_ state: ProductPageState) async throws -> (ProductPagesViewModel, ProductPage) {
        let services = FakeProductPagesServices()
        services.pushPrivateDiary(state)
        let model = await ProductPagesTestModel.make(services, queue: ChangeQueue())
        return try (model, ProductPagesTestModel.page(model, PageID.privateDiaryPushed))
    }

    @Test func aWaitingPageOffersTheAnswers() async throws {
        let (model, page) = try await model(.waitingForReview)
        #expect(model.statusNote(of: page)?.action != .sampleAnswer, "A real account cancels, or waits")
        SampleStage.open()
        defer { SampleStage.close() }
        let note = try #require(model.statusNote(of: page))
        #expect(note.title == SampleText.pageWaiting)
        #expect(note.message == SampleText.waitingDetail)
        #expect(note.action == .sampleAnswer)
    }

    @Test func theAnswerGoesToThePagesReview() async throws {
        SampleStage.open()
        defer { SampleStage.close() }
        let (model, page) = try await model(.waitingForReview)
        var answered: [(SampleReviewAnswer, ReviewItemPart)] = []
        model.answerSample = { answered.append(($0, $1)) }
        await model.showSampleAnswer(.approval, to: page)
        #expect(answered.count == 1)
        #expect(answered.first?.0 == .approval)
        #expect(try answered.first?.1.resourceID == #require(page.editing).id)
    }

    @Test func aRejectedPageSaysItWasInTheSample() async throws {
        SampleStage.open()
        defer { SampleStage.close() }
        let (model, page) = try await model(.rejected)
        let note = try #require(model.statusNote(of: page))
        #expect(note.title == SampleText.pageRejected)
        #expect(note.message == SampleText.pageRejectedDetail)
        #expect(note.action == nil)
    }

    @Test func submitsToastSaysNothingWasSent() {
        #expect(ReleaseViewModel.sentText(2) == "Sent 2 things to Apple.")
        SampleStage.open()
        defer { SampleStage.close() }
        #expect(ReleaseViewModel.sentText(2) == "Submitted 2 in the sample. Nothing was sent to Apple.")
        #expect(ReviewShotsAfterPush.sinceLine(.now) == SampleText.reviewShotPushed)
        #expect(ScreenshotsPlace.sent.title == SampleText.submittedShort)
    }

    @Test func submittedOnCountsFromToday() {
        let now = Date.now
        #expect(SampleText.submittedOn(now, now: now, calendar: .current) == "Submitted today")
        #expect(SampleText.submittedOn(nil, now: now, calendar: .current) == "Submitted")
    }
}
