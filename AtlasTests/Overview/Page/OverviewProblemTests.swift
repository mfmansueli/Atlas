//
//  OverviewProblemTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// README-DS §19: one banner says that Apple didn't answer and how old the
/// page is; Apple's own words stay in Details.
@Suite("Overview · Apple didn’t answer")
struct OverviewProblemTests {
    private let server = AppStoreConnectError.server(statusCode: 500, detail: "UNEXPECTED_ERROR: try later")

    @Test func whatWasReadBeforeSaysFromWhen() {
        let problem = OverviewProblem(error: server, readAt: OverviewTestSupport.now, now: OverviewTestSupport.now.addingTimeInterval(600))
        #expect(problem.title == "Apple didn’t answer.")
        #expect(problem.message?.hasPrefix("This is from ") == true)
        #expect(problem.message?.contains("UNEXPECTED_ERROR") == false)
        #expect(problem.kind == .warning)
    }

    @Test func withNothingFromBeforeItSaysWhatToDo() {
        #expect(OverviewProblem(error: server, readAt: nil).message == "Try again in a minute.")
        let refused = OverviewProblem(error: AppStoreConnectError.unauthorized, readAt: nil)
        #expect(refused.title == "Apple refused this key.")
        #expect(refused.message == "Check it in Settings → Accounts.")
        #expect(OverviewProblem(error: AppStoreConnectError.rateLimited, readAt: nil).title == "Apple’s hourly limit was reached.")
        #expect(OverviewProblem(error: AppStoreConnectError.forbidden(detail: nil), readAt: nil).message == "Use an Admin or App Manager key.")
    }

    /// Another key wouldn't help.
    @Test func anAgreementToSignSaysWhoSignsIt() {
        let unsigned = AppStoreConnectError.forbidden(code: "FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED", detail: "Sign it.")
        let problem = OverviewProblem(error: unsigned, readAt: nil)
        #expect(problem.title == "Apple has an agreement to sign.")
        #expect(problem.message == "The Account Holder signs it in App Store Connect → Business.")
        #expect(problem.details?.contains("FORBIDDEN.REQUIRED_AGREEMENTS") == true)
    }

    @Test func withoutInternetItsTheConnection() {
        let offline = OverviewProblem(error: URLError(.notConnectedToInternet), readAt: nil)
        #expect(offline.kind == .offline)
        #expect(offline.title == "Atlas can’t reach Apple.")
        #expect(offline.message == "Check your connection and try again.")
    }
}
