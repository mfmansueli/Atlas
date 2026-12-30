//
//  AgeRatingAnswerRefusalTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple may not take the answers while the app only has a version on the
/// App Store: Atlas says what to do, with Apple's words in Details.
@MainActor
@Suite("Age rating · an answer Apple refused")
struct AgeRatingAnswerRefusalTests {
    private let state = AppStoreConnectError.rejected(statusCode: 409, code: "STATE_ERROR", detail: "The resource can’t be edited in its state.")
    private let answer = [PushRequest(method: .patch, path: "/v1/ageRatingDeclarations/age-1")]

    @Test func aStateRefusalSaysWhatToDo() throws {
        let refusal = try #require(AgeRatingAnswerRefusal(state, requests: answer))
        #expect(refusal.copy.summary == "Apple doesn’t take age rating answers for this version now. Start the next one, then send them again.")
        #expect(refusal.copy.details?.contains("The resource can’t be edited in its state.") == true)
        #expect(refusal.copy.summary.count <= 110)
    }

    @Test func anythingElseIsntOne() {
        #expect(AgeRatingAnswerRefusal(state, requests: [PushRequest(method: .patch, path: "/v1/appInfos/1")]) == nil)
        let value = AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR.ATTRIBUTE.INVALID", detail: nil)
        #expect(AgeRatingAnswerRefusal(value, requests: answer) == nil)
        #expect(AgeRatingAnswerRefusal(AppStoreConnectError.rateLimited) == nil)
    }

    @Test func theQuestionsSheetShowsItAndKeepsTheAnswers() async throws {
        let question = OverviewQuestionBuilder(appName: "Alba").question(.sharedLocation)
        let drafts = OverviewQuestionDraftStore(defaults: nil)
        let refusal = try #require(AgeRatingAnswerRefusal(state))
        let model = OverviewQuestionsModel(appID: "alba", questions: [question], drafts: drafts) { _ in throw refusal }
        model.choose(AgeRatingAnswer.negative.rawValue)
        model.next()
        #expect(await model.save() == false)
        #expect(model.error == refusal.copy)
        #expect(!drafts.answers(for: "alba", to: [question]).isEmpty)
    }
}
