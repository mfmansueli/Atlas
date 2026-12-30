//
//  AppStoreConnectErrorCodeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple's codes are compared by prefix, level by level, and a 403 for an
/// agreement is told from one for the key's role.
@Suite("AppStoreConnectError · codes")
struct AppStoreConnectErrorCodeTests {
    private func rejected(_ code: String?) -> AppStoreConnectError {
        .rejected(statusCode: 409, code: code, detail: nil)
    }

    @Test func aLevelUnderAPrefixCounts() {
        #expect(AppStoreConnectError.code("STATE_ERROR", isUnder: "STATE_ERROR"))
        #expect(AppStoreConnectError.code("STATE_ERROR.ENTITY_STATE_INVALID", isUnder: "STATE_ERROR"))
        #expect(!AppStoreConnectError.code("STATE_ERRORS", isUnder: "STATE_ERROR"), "Another code that starts the same")
        #expect(!AppStoreConnectError.code("ENTITY_ERROR", isUnder: "ENTITY_ERROR.ATTRIBUTE"))
        #expect(!AppStoreConnectError.code(nil, isUnder: "STATE_ERROR"))
    }

    @Test func aMoreSpecificCodeIsStillTheSameRefusal() {
        #expect(rejected("ENTITY_ERROR.ATTRIBUTE.INVALID.DUPLICATE").isDuplicate)
        #expect(rejected("ENTITY_ERROR.ATTRIBUTE.INVALID.DUPLICATE.DIFFERENT_ACCOUNT").isDuplicate)
        #expect(!rejected("ENTITY_ERROR.ATTRIBUTE.INVALID").isDuplicate)
        #expect(rejected("ENTITY_ERROR.ATTRIBUTE.INVALID.UNMODIFIABLE.NEW_LEVEL").isUnmodifiable)
        #expect(rejected("STATE_ERROR.SCREENSHOT_SET").isStateError)
        #expect(!rejected("ENTITY_ERROR").isStateError)
        #expect(!rejected(nil).isStateError)
    }

    @Test func theCodeOnlyCountsWithItsStatus() {
        let failure = AppStoreConnectError.server(statusCode: 500, code: "STATE_ERROR", detail: nil)
        #expect(!failure.isStateError)
        #expect(!AppStoreConnectError.server(statusCode: 500, code: "PARAMETER_ERROR", detail: nil).isParameterError)
        #expect(AppStoreConnectError.server(statusCode: 400, code: "PARAMETER_ERROR.INVALID", detail: nil).isParameterError)
    }

    // MARK: - 403

    @Test func anUnsignedAgreementIsNotTheKeysRole() {
        let unsigned = AppStoreConnectError.forbidden(code: "FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED", detail: "Sign it.")
        #expect(unsigned.isAgreementRefusal)
        #expect(!unsigned.isRoleRefusal)
        let role = AppStoreConnectError.forbidden(code: "FORBIDDEN_ERROR", detail: "No.")
        #expect(role.isRoleRefusal)
        #expect(!role.isAgreementRefusal)
        #expect(AppStoreConnectError.forbidden(detail: nil).isRoleRefusal)
        #expect(!rejected("FORBIDDEN_ERROR").isRoleRefusal)
        #expect(!AppStoreConnectError.unauthorized.isRoleRefusal)
    }

    /// A push keeps its failures as text.
    @Test(arguments: [
        ("FORBIDDEN_ERROR — This key can’t do that.", true),
        ("HTTP 403", true),
        ("This key can’t do that.\nDetails: FORBIDDEN_ERROR — No.", true),
        ("FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED — Sign it.", false),
        ("ENTITY_ERROR — Not available.", false),
        ("HTTP 4031", false),
        ("", false),
    ])
    func aRoleRefusalIsReadBackFromItsText(text: String, isRole: Bool) {
        #expect(AppStoreConnectError.isRoleRefusal(inText: text) == isRole)
    }

    // MARK: - What's kept

    @Test func everyRefusalKeepsApplesCode() {
        func error(_ status: Int) -> AppStoreConnectError {
            AppStoreConnectError(statusCode: status, body: Data(#"{"errors":[{"status":"\#(status)","code":"SOME.CODE","title":"T","detail":"D"}]}"#.utf8))
        }
        for status in [400, 403, 404, 409, 422, 500] {
            #expect(error(status).code == "SOME.CODE", "\(status)")
            #expect(error(status).pushFailureText == "SOME.CODE — D", "\(status)")
        }
        #expect(AppStoreConnectError.forbidden(detail: nil).pushFailureText == "HTTP 403")
        #expect(AppStoreConnectError.notFound(detail: "Gone.").pushFailureText == "HTTP 404 — Gone.")
    }
}
