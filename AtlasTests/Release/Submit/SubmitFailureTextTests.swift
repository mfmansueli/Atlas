//
//  SubmitFailureTextTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the sheet says when App Store Connect refuses: Atlas's sentence
/// with the thing's name, and Apple's words under Details.
@Suite("Submit · When it’s refused")
struct SubmitFailureTextTests {
    private typealias Fixtures = SubmitFixtures

    private static let refusal = AppStoreConnectError.rejected(statusCode: 409, code: "STATE_ERROR", detail: "This resource cannot be reviewed.")

    private func copy(
        _ step: SubmissionFailure.Step, message: String = "No.", leavesDraft: Bool = false, underlying: AppStoreConnectError? = refusal
    ) -> AppleErrorCopy {
        SubmitFailureText(names: Fixtures.names).copy(SubmissionFailure(step: step, message: message, leavesDraft: leavesDraft, underlying: underlying))
    }

    @Test func aRefusedItemIsNamed() {
        let copy = copy(.add(Fixtures.part(Fixtures.mood)))
        #expect(copy.summary == "App Store Connect didn’t take Mood Calendar. Nothing went to App Review.")
        #expect(copy.details?.contains("This resource cannot be reviewed.") == true)
    }

    /// Something that isn't named is said by its kind.
    @Test func anUnknownItemIsSaidByItsKind() {
        #expect(copy(.add(ReviewItemPart(kind: .productPage, resourceID: "x"))).summary.hasPrefix("App Store Connect didn’t take Product page."))
    }

    @Test func aDraftThatStaysIsSaid() {
        #expect(copy(.send, leavesDraft: true).summary.hasSuffix("A draft stays in App Store Connect."))
        // The connection was lost: the next try goes on from there.
        #expect(copy(.send, leavesDraft: true, underlying: nil).summary.hasSuffix("Submit again to go on from here."))
        #expect(!copy(.send).summary.contains("draft"))
    }

    /// Atlas stopped these itself: nothing of Apple's to show.
    @Test func whatAtlasStoppedHasNoDetails() {
        for step: SubmissionFailure.Step in [.placeTaken(withVersion: false), .alreadySent, .someoneAdded(["Mood Calendar"]), .tooMany] {
            let copy = copy(step, message: "Atlas’s own words.")
            #expect(copy.summary == "Atlas’s own words.")
            #expect(copy.details == nil)
        }
    }

    /// "(In-App Event 6740…)" in Apple's reasons becomes its name.
    @Test func applesReasonsNameTheThing() {
        let text = SubmitFailureText(names: Fixtures.names)
        let message = "Supplied date must be in the future (\(AppStoreConnectError.eventMarker)mood-v)"
        #expect(text.naming(message) == "Supplied date must be in the future (“Mood Calendar”)")
        #expect(text.naming(nil) == nil)
    }

    @Test func aRefusedSendFindsTheThingsItsAbout() throws {
        let body = Data(#"""
        {"errors":[{"status":"409","code":"STATE_ERROR.ENTITY_STATE_INVALID","title":"x",
        "detail":"This resource cannot be reviewed, please check associated errors to see why.",
        "meta":{"associatedErrors":{
          "/v1/appEvents/mood-v":[{"code":"ENTITY_ERROR.ATTRIBUTE.REQUIRED","status":"409","title":"x",
             "detail":"You must provide a value for the attribute 'deepLink' with this request"}]
        }}}]}
        """#.utf8)
        let error = AppStoreConnectError(statusCode: 409, body: body)
        let failure = try SubmissionFailure(step: .send, message: #require(error.errorDescription), underlying: error)
        let parts = Fixtures.all.flatMap(\.parts)
        #expect(failure.refusedParts(among: parts) == [Fixtures.part(Fixtures.mood)])
        #expect(SubmitFailureText(names: Fixtures.names).copy(failure).details?.contains("“Mood Calendar”") == true)
    }

    /// Only a no is a refusal: the rest can go on from where it stopped.
    @Test func whatIsntARefusal() {
        let part = Fixtures.part(Fixtures.mood)
        let errors: [AppStoreConnectError?] = [nil, .unauthorized, .server(statusCode: 503, code: nil, detail: nil)]
        for error in errors {
            let failure = SubmissionFailure(step: .add(part), message: "", underlying: error)
            #expect(!failure.isRefusal)
            #expect(failure.refusedParts(among: [part]).isEmpty)
        }
        #expect(SubmissionFailure(step: .add(part), message: "", underlying: .notFound(detail: nil)).isRefusal)
    }
}
