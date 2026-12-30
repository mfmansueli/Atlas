//
//  AppleErrorCopyTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("AppleErrorCopy")
struct AppleErrorCopyTests {
    @Test func aServerFailureSaysToTryAgainAndKeepsTheCodeInDetails() {
        let copy = AppleErrorCopy("Prices didn’t load.", error: AppStoreConnectError.server(statusCode: 503, detail: nil))
        #expect(copy.summary == "Prices didn’t load. Apple didn’t answer. Try again in a minute.")
        #expect(copy.details == "HTTP 503")
    }

    @Test func aRefusedChangeKeepsApplesCodeAndText() {
        let error = AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR", detail: "Not available.")
        let copy = AppleErrorCopy("The price wasn’t saved.", error: error)
        #expect(copy.summary == "The price wasn’t saved. Apple refused the change. See Details.")
        #expect(copy.details == "ENTITY_ERROR — Not available.")
    }

    @Test func aForbiddenKeyAsksForAnotherRole() {
        let copy = AppleErrorCopy("Analytics didn’t load.", error: AppStoreConnectError.forbidden(detail: nil))
        #expect(copy.summary.hasSuffix("Use an Admin or App Manager key."))
        #expect(copy.details == "HTTP 403")
    }

    @Test func aRefusalNamesTheRolesTheRequestTakes() {
        let replies = AppleRoleNeed(method: "POST", path: "/v1/customerReviewResponses", keyKind: .team)
        let error = AppStoreConnectError.forbidden(code: "FORBIDDEN_ERROR", detail: "No.", needs: replies)
        let copy = AppleErrorCopy("The reply wasn’t sent.", error: error)
        #expect(copy.summary == "The reply wasn’t sent. \(replies.step)")
        #expect(copy.details == "FORBIDDEN_ERROR — No.")
        #expect(copy.fixTopic == .notAllowed)
    }

    @Test func anAgreementToSignIsNotTheKeys() {
        let need = AppleRoleNeed(method: "POST", path: "/v1/appPriceSchedules", keyKind: .team)
        let error = AppStoreConnectError.forbidden(code: "FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED", detail: "Sign it.", needs: need)
        let copy = AppleErrorCopy("The price wasn’t saved.", error: error)
        #expect(copy.summary
            == "The price wasn’t saved. Apple has an agreement to sign. The Account Holder signs it in App Store Connect → Business.")
        #expect(copy.details == "FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED — Sign it.")
        #expect(copy.fixTopic == .refused)
    }

    @Test func aRefusedFieldIsNamed() {
        let named = AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR.ATTRIBUTE.INVALID", detail: "No.", fields: ["contactPhone"])
        #expect(AppleErrorCopy("The notes weren’t saved.", error: named).summary == "The notes weren’t saved. Apple refused Phone. See Details.")
        let unnamed = AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR", detail: "No.", fields: ["somethingNew"])
        #expect(AppleErrorCopy("It wasn’t saved.", error: unnamed).summary == "It wasn’t saved. Apple refused the change. See Details.")
        let query = AppStoreConnectError.server(statusCode: 400, code: "PARAMETER_ERROR.INVALID", detail: "No.", fields: ["vendorNumber"])
        #expect(AppleErrorCopy("Sales didn’t load.", error: query).summary == "Sales didn’t load. Apple refused Vendor number. See Details.")
    }

    @Test func beingOfflineSaysToCheckTheConnection() {
        let copy = AppleErrorCopy("Reviews didn’t load.", error: URLError(.notConnectedToInternet))
        #expect(copy.summary == "Reviews didn’t load. Atlas can’t reach Apple. Check your connection and try again.")
        #expect(copy.details?.contains("URLError -1009") == true)
    }

    @Test func aCancelledTaskAddsNoStepAndNoDetails() {
        let copy = AppleErrorCopy("Stopped.", error: CancellationError())
        #expect(copy.summary == "Stopped.")
        #expect(copy.details == nil)
        #expect(copy.text == "Stopped.")
    }

    @Test func textPutsDetailsOnTheirOwnLine() {
        let copy = AppleErrorCopy(summary: "Didn’t load. Try again.", details: "HTTP 500")
        #expect(copy.text == "Didn’t load. Try again.\nDetails: HTTP 500")
    }

    @Test func blankDetailsAreDropped() {
        #expect(AppleErrorCopy(summary: "Didn’t load.", details: "  \n").details == nil)
    }

    @Test func anyOtherErrorSaysToTryAgainAndKeepsItsDomain() {
        let error = NSError(domain: "AVFoundationErrorDomain", code: -11800)
        let copy = AppleErrorCopy("The video wasn’t made.", error: error)
        #expect(copy.summary == "The video wasn’t made. Try again.")
        #expect(copy.details?.contains("AVFoundationErrorDomain -11800") == true)
    }
}
