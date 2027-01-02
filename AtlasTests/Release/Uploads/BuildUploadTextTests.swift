//
//  BuildUploadTextTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// An upload in plain words, with Apple's codes and texts only in Details.
@Suite("Build uploads · words")
struct BuildUploadTextTests {
    private typealias Fix = BuildUploadFixtures

    @Test func aReasonIsItsCodeAndItsText() {
        #expect(Fix.missingPurpose.text == "90683 · Missing purpose string in Info.plist.")
        #expect(BuildUploadReason(code: nil, description: "Invalid icon.").text == "Invalid icon.")
        #expect(BuildUploadReason(code: "90683", description: " ").text == "90683")
        #expect(BuildUploadReason(code: nil, description: nil).text == nil)
    }

    @Test func detailsStartWithWhyItWasRefused() {
        let upload = Fix.upload(
            "214", .failed, errors: [Fix.missingPurpose, Fix.largeIcon], warnings: [BuildUploadReason(code: "90725", description: "Older SDK.")],
            infos: [BuildUploadReason(code: nil, description: "Symbols are missing.")]
        )
        #expect(upload.details == """
        90683 · Missing purpose string in Info.plist.
        90717 · Invalid large app icon.
        Warning: 90725 · Older SDK.
        Note: Symbols are missing.
        """)
    }

    @Test func notesAloneArentWorthOpening() {
        #expect(Fix.upload("212", .complete, infos: [BuildUploadReason(code: nil, description: "Symbols are missing.")]).details == nil)
        #expect(Fix.upload("212", .complete).details == nil)
    }

    /// Apple's text is never in the row itself.
    @Test func theStateIsSaidWithoutApplesWords() {
        #expect(Fix.upload("214", .failed, errors: [Fix.missingPurpose]).statusText == "Apple couldn’t process it")
        #expect(Fix.upload("214", .failed).statusText == "Apple couldn’t process it and gave no reason")
        #expect(Fix.upload("214", .processing).statusText == "Apple is still processing it")
        #expect(Fix.upload("214", .awaitingUpload).statusText == "Apple doesn’t have all of it yet")
    }

    @Test func theVersionSaysWhichBuildAndWhatToDo() {
        #expect(Fix.upload("214", .failed).problemText == "Apple couldn’t process build 214. Upload a new one.")
        #expect(Fix.upload("214", .processing).problemText == "Apple is still processing build 214.")
        #expect(Fix.upload("214", .awaitingUpload).problemText == "Apple doesn’t have all of build 214 yet.")
    }

    @Test func warningsAreCounted() {
        #expect(Fix.upload("212", .complete).warningText == nil)
        #expect(Fix.upload("212", .complete, warnings: [Fix.largeIcon]).warningText == "1 warning from Apple")
        #expect(Fix.upload("212", .complete, warnings: [Fix.largeIcon, Fix.missingPurpose]).warningText == "2 warnings from Apple")
    }
}
