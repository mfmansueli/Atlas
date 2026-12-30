//
//  PurchaseVersionHistoryTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

@Suite("Purchase version history")
struct PurchaseVersionHistoryTests {
    private typealias Data = PromotedTestData

    @Test func theNewestIsNextOnlyWhenItIsntApproved() {
        let live = Data.version(1, "APPROVED", picture: "a")
        let draft = Data.version(2, "PREPARE_FOR_SUBMISSION", picture: "b")
        let both = PurchaseVersionHistory([live, draft])
        #expect(both.live == live)
        #expect(both.next == draft)
        #expect(both.newPicture?.id == "b")
        #expect(both.newestPicture?.id == "b")
        #expect(PurchaseVersionHistory([live]).next == nil)
        #expect(PurchaseVersionHistory([live]).newestPicture?.id == "a")
    }

    @Test func replacedVersionsArentThere() {
        let history = PurchaseVersionHistory([Data.version(1, "REPLACED_WITH_NEW_VERSION", picture: "a"), Data.version(2, "APPROVED", picture: "b")])
        #expect(history.versions.map(\.number) == [2])
    }

    @Test func aRejectionBeforeANewerApprovalIsOver() {
        let over = PurchaseVersionHistory([Data.version(1, "REJECTED"), Data.version(2, "APPROVED")])
        #expect(over.next == nil)
        #expect(over.live?.number == 2)
        #expect(PurchaseVersionHistory([Data.version(3, "REJECTED"), Data.version(2, "APPROVED")]).next?.number == 3)
    }

    @Test func aFailedOrUnfinishedPictureIsntThePicture() {
        var version = Data.version(1, "PREPARE_FOR_SUBMISSION", picture: "failed")
        version.pictures[0].delivery = "FAILED"
        var unfinished = Data.picture("unfinished")
        unfinished.delivery = "AWAITING_UPLOAD"
        version.pictures += [unfinished, Data.picture("good")]
        #expect(version.picture?.id == "good")
    }

    @Test func aCopyOfThePictureIsTheSame() {
        var copy = Data.picture("a")
        copy.id = "copy"
        #expect(copy.isSame(as: Data.picture("a")))
        #expect(!Data.picture("b").isSame(as: Data.picture("a")))
    }

    @Test func changedTextsNameTheirLanguages() {
        let text = PurchaseVersion.Text(name: "Annual", detail: "Everything, for a year")
        let other = PurchaseVersion.Text(name: "Annual", detail: "Everything")
        let history = PurchaseVersionHistory([
            Data.version(1, "APPROVED", texts: ["en-US": text, "pt-BR": text]),
            Data.version(2, "PREPARE_FOR_SUBMISSION", texts: ["en-US": text, "pt-BR": other, "de-DE": text]),
        ])
        #expect(history.newTextLocales == ["de-DE", "pt-BR"])
        #expect(history.next?.text(preferring: "fr-FR") == text, "English when the language isn't there")
    }

    @Test func applesAddressGetsItsSize() {
        #expect(Data.picture("a").url(side: 256)?.absoluteString == "https://example.invalid/a/256x256.png")
    }
}
