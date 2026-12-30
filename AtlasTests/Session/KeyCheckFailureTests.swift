//
//  KeyCheckFailureTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("KeyCheckFailure")
struct KeyCheckFailureTests {
    @Test func appleAnswersMapToTheDesignsErrors() {
        #expect(KeyCheckFailure(AppStoreConnectError.unauthorized) == .rejected)
        #expect(KeyCheckFailure(AppStoreConnectError.forbidden(detail: "role")) == .roleTooLow)
        #expect(KeyCheckFailure(AppStoreConnectError.rateLimited)
            == .other("Apple’s hourly limit was reached. Try again in a few minutes.\nDetails: HTTP 429"))
    }

    /// Another key wouldn't help: the team has something to sign.
    @Test func anAgreementToSignIsntTheKeysRole() {
        let unsigned = AppStoreConnectError.forbidden(code: "FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED", detail: "Sign it.")
        #expect(KeyCheckFailure(unsigned) == .other(
            "Apple has an agreement to sign. The Account Holder signs it in App Store Connect → Business."
                + "\nDetails: FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED — Sign it."
        ))
    }

    @Test(arguments: [URLError.Code.notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .timedOut])
    func networkErrorsMeanOffline(code: URLError.Code) {
        #expect(KeyCheckFailure(URLError(code)) == .offline)
    }

    @Test func otherURLErrorsSayWhatToDoAndKeepTheirMessageInDetails() {
        let error = URLError(.badServerResponse)
        #expect(KeyCheckFailure(error) == .other("Try again in a minute.\nDetails: \(error.localizedDescription) (URLError \(error.code.rawValue))"))
    }

    @Test func titlesNameTheStatusCode() {
        #expect(KeyCheckFailure.rejected.title.contains("401"))
        #expect(KeyCheckFailure.roleTooLow.title.contains("403"))
        #expect(KeyCheckFailure.roleTooLow.message().contains("App Manager"))
        #expect(KeyCheckFailure.other("Nope").message() == "Nope")
    }

    /// An own key has no role to choose: what it needs is the person's access.
    @Test func anOwnKeysErrorsSayWhatAnOwnKeyNeeds() {
        #expect(KeyCheckFailure.roleTooLow.message(for: .individual).contains("Ask an Admin"))
        #expect(!KeyCheckFailure.roleTooLow.message(for: .individual).contains("Team Key"))
        #expect(KeyCheckFailure.rejected.message(for: .individual).contains("your own key"))
        #expect(KeyCheckFailure.offline.message(for: .individual) == KeyCheckFailure.offline.message())
    }
}
