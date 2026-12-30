//
//  StorePageErrorReporterTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the Store Page and Screenshots say when they didn't load. The page
/// is the only place: no banner repeats it.
@Suite("StorePageErrorReporter")
struct StorePageErrorReporterTests {
    @Test(arguments: [
        AppStoreConnectError.rateLimited, .notFound(detail: nil), .rejected(statusCode: 403, code: "FORBIDDEN_ERROR", detail: "No access"),
    ])
    func itSaysWhatHappened(error: AppStoreConnectError) {
        let message = StorePageErrorReporter.message(for: error)
        #expect(message == AppleErrorCopy("This section didn’t load.", error: error).text)
        #expect(message.hasPrefix("This section didn’t load. "))
    }

    @Test func beingOfflineSaysWhatToDo() {
        let message = StorePageErrorReporter.message(for: URLError(.notConnectedToInternet))
        #expect(message.hasPrefix("This section didn’t load. Atlas can’t reach Apple. Check your connection and try again."))
    }

    @Test func otherErrorsKeepTheirTextInDetails() {
        let error = CocoaError(.fileReadCorruptFile)
        let message = StorePageErrorReporter.message(for: error)
        #expect(message.hasPrefix("This section didn’t load. Try again.\nDetails: "))
        #expect(message.contains(error.localizedDescription))
    }

    @Test func applesErrorIsNeverTheMessage() {
        let error = AppStoreConnectError.server(statusCode: 503, detail: nil)
        #expect(
            StorePageErrorReporter.message(for: error)
                == "This section didn’t load. Apple didn’t answer. Try again in a minute.\nDetails: HTTP 503"
        )
    }
}
