//
//  KeyAccessCheckTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("KeyAccessCheck")
struct KeyAccessCheckTests {
    private func check(apps: Int, sales: SalesAccess = .readable) -> KeyAccessCheck {
        KeyAccessCheck(appCount: apps, milliseconds: 182, salesAccess: sales, date: Date(timeIntervalSince1970: 0))
    }

    @Test func connectionSummaryCountsAppsAndSaysWhen() {
        let checked = Date(timeIntervalSince1970: 0)
        #expect(check(apps: 6).connectionSummary(now: checked) == "Connected · 6 apps · checked just now")
        #expect(check(apps: 1).connectionSummary(now: checked.addingTimeInterval(59)) == "Connected · 1 app · checked just now")
        #expect(check(apps: 1).connectionSummary(now: checked.addingTimeInterval(7200)).contains("2 hours ago"))
    }

    @Test func salesSummarySaysWhatSuggestionsCanUse() {
        #expect(check(apps: 6).salesSummary().contains("read Sales and Trends"))
        #expect(check(apps: 6, sales: .notAllowed).salesSummary().contains("purchasing power only"))
        #expect(check(apps: 6, sales: .unknown).salesSummary().contains("Couldn’t check"))
        // No role gives an own key sales: whatever was answered.
        #expect(check(apps: 6).salesSummary(for: .individual).contains("team keys"))
    }

    @Test func roundTripsThroughJSON() throws {
        let original = check(apps: 3, sales: .notAllowed)
        let decoded = try JSONDecoder().decode(KeyAccessCheck.self, from: JSONEncoder().encode(original))
        #expect(decoded == original)
    }
}
