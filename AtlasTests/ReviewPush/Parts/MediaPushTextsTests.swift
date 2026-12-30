//
//  MediaPushTextsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What a pushed or refused file says in Review & Push and over MCP: that
/// Apple is still processing it, and why Apple didn't take it, in Atlas's
/// words with Apple's in Details.
@MainActor
@Suite("Pushed files · what the row says")
struct MediaPushTextsTests {
    @Test func aFileStillWithAppleSaysSoAfterItsPushed() {
        #expect(MediaPushResult(id: "set").note(isVideo: true) == nil)
        let video = "Apple is processing it. A video can take up to 24 hours."
        #expect(MediaPushResult(id: "set", isProcessing: true).note(isVideo: true) == video)
        #expect(MediaPushResult(id: "set", isProcessing: true).note(isVideo: false) == "Apple is processing it.")
    }

    @Test func thePushControllerKeepsTheNoteAndMCPReadsIt() async throws {
        let queue = ChangeQueue()
        queue.upsert(PushFixtures.price("BRA"))
        let push = PushController(queue: queue, history: PushHistory(), transport: FakePushTransport())
        push.push(queue.changes)
        await push.waitUntilFinished()
        #expect(MCPPushSnapshot(push).items.first?.json["note"] == nil)

        push.noteSent(MediaPushResult(id: "set-1", isProcessing: true), isVideo: true, at: 0)
        #expect(push.items.first?.createdID == "set-1")
        let item = try #require(MCPPushSnapshot(push).items.first)
        #expect(item.json["status"] == "done")
        #expect(item.json["note"] == "Apple is processing it. A video can take up to 24 hours.")
    }

    @Test func aRefusalPutsApplesWordsInDetails() {
        let apple = "The image couldn’t be read."
        let errors: [any LocalizedError] = [
            ProductPageScreenshotsPushError.refused(fileName: "a.png", details: apple),
            InAppEventArtworkPushError.refused(fileName: "a.png", details: apple),
            PurchaseReviewScreenshotPushError.refused(fileName: "a.png", details: apple),
        ]
        for error in errors {
            let copy = RefreshProblem.copy(fromText: error.errorDescription ?? "")
            #expect(copy.summary == "Apple couldn’t process “a.png”.")
            #expect(copy.details == apple)
        }
        let image = RefreshProblem.copy(fromText: RetentionPushError.imageRefused(state: "FAILED", details: apple).errorDescription ?? "")
        #expect(image.summary == "Apple refused the image. Choose another one.")
        #expect(image.details == apple)
        let noReason = RefreshProblem.copy(fromText: ProductPageScreenshotsPushError.refused(fileName: "a.png", details: nil).errorDescription ?? "")
        #expect(noReason.details == nil)
    }
}
