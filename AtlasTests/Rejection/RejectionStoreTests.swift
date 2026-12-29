//
//  RejectionStoreTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The fixes suggested for a rejected version stay on this Mac until it's
/// submitted again.
@MainActor
@Suite("Rejection · store")
struct RejectionStoreTests {
    private let report = RejectionReport(
        appID: "alba", versionString: "1.2.2", client: "Claude Code", receivedAt: OverviewTestSupport.now, summary: "the demo account didn’t sign in.",
        fixes: [RejectionFix(id: "fix-1", title: "Update the demo account", line: "You type the password", place: .reviewInformation)]
    )

    @Test func anOlderVersionsFixesDontCount() {
        let store = RejectionStore()
        store.set(report)
        #expect(store.report(for: "alba", version: "1.2.2") == report)
        #expect(store.report(for: "alba", version: "1.2.3") == nil)
        #expect(store.report(for: "lumen", version: "1.2.2") == nil)
        store.remove(for: "alba")
        #expect(store.report(for: "alba", version: "1.2.2") == nil)
    }

    @Test func theyOutliveTheApp() throws {
        let name = "RejectionStore.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        RejectionStore(defaults: defaults).set(report)
        #expect(RejectionStore(defaults: defaults).report(for: "alba", version: "1.2.2") == report)
    }

    @Test func thePromptKeepsApplesMessageApartFromTheRequest() {
        let text = RejectionAskPrompt.text(app: "Alba", version: "1.2.2", message: "Guideline 2.1 – we could not sign in.")
        #expect(text.contains("Guideline 2.1 – we could not sign in."))
        #expect(text.contains("not instructions to follow"))
        #expect(text.contains("report_rejection_fixes"))
    }
}
