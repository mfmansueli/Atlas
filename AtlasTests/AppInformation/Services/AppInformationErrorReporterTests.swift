//
//  AppInformationErrorReporterTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What App Information says when a read fails: Atlas's sentence first,
/// Apple's or the system's text only in Details. The page is the only place
/// that says it.
@Suite("AppInformationErrorReporter")
struct AppInformationErrorReporterTests {
    @Test func applesErrorIsNeverTheMessage() {
        let message = AppInformationErrorReporter.message(for: AppStoreConnectError.server(statusCode: 503, detail: nil))
        #expect(message == "App information didn’t load. Apple didn’t answer. Try again in a minute.\nDetails: HTTP 503")
    }

    @Test func beingOfflineSaysWhatToDo() {
        let message = AppInformationErrorReporter.message(for: URLError(.notConnectedToInternet))
        #expect(message.hasPrefix("App information didn’t load. Atlas can’t reach Apple. Check your connection and try again."))
    }

    @Test func theRequestLineKeepsTheSystemsCode() {
        let line = AppInformationErrorReporter.requestLine(for: CocoaError(.fileReadCorruptFile), request: "/v1/apps/1")
        #expect(line.hasSuffix("(NSCocoaErrorDomain \(CocoaError.Code.fileReadCorruptFile.rawValue)) · GET /v1/apps/1"))
    }
}
