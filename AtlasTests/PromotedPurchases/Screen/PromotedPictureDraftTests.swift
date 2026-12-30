//
//  PromotedPictureDraftTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The picture in a sheet: checked right away, kept only when Apple would
/// take it.
@MainActor
@Suite("Promoted picture draft")
struct PromotedPictureDraftTests {
    private func draft(reading lines: [String] = []) -> PromotedPictureDraft {
        PromotedPictureDraft(app: PromotedTestData.app, folder: PromotedTestData.folder(), reader: { _ in lines })
    }

    @Test func aGoodPictureIsKept() {
        let draft = draft()
        draft.take(PromotedTestData.png(), fileName: "annual.png")
        #expect(draft.file?.fileName == "annual.png")
        #expect(draft.problem == nil)
        #expect(draft.url != nil)
        draft.clear()
        #expect(draft.file == nil)
    }

    @Test func aBadOneSaysWhyAndKeepsTheLast() {
        let draft = draft()
        draft.take(PromotedTestData.png(), fileName: "first.png")
        draft.take(PromotedTestData.png(side: 512), fileName: "small.png")
        #expect(draft.file?.fileName == "first.png")
        #expect(draft.problem?.contains("512 × 512") == true)
        draft.take(PromotedTestData.png(), fileName: "annual.png")
        #expect(draft.problem == nil, "The next one clears it")
    }

    @Test func aPriceInItIsAWarning() async {
        let draft = draft(reading: ["Only $39.99"])
        draft.take(PromotedTestData.png(), fileName: "annual.png")
        await draft.finishTextCheck()
        #expect(draft.file != nil, "The person decides: the check reads letters, and can be wrong")
        #expect(draft.warning != nil)
    }
}
