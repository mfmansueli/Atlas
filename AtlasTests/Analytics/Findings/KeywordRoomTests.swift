//
//  KeywordRoomTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Languages whose keywords field has room, counted as App Store Connect
/// counts it.
@Suite("Analytics · room in the keywords")
struct KeywordRoomTests {
    private func context(_ used: [(StoreLocale, Int)]) -> AnalyticsContext {
        var context = AnalyticsContext()
        context.keywords = used.map { KeywordRoom(locale: $0.0, used: $0.1) }
        return context
    }

    @Test func fullFieldsAreNoFinding() {
        #expect(FindingRules.keywordRoom(context([(.german, 99), (.japanese, 71)]), now: .now).isEmpty)
        #expect(FindingRules.keywordRoom(.empty, now: .now).isEmpty)
    }

    @Test func oneLanguageIsNamed() throws {
        let finding = try #require(FindingRules.keywordRoom(context([(.german, 99), (.japanese, 40)]), now: .now).first)
        #expect(finding.title == "Japanese keywords have 60 characters free")
        #expect(finding.why.hasPrefix("Japanese uses 40 of 100."))
        #expect(finding.why.count <= 110)
        #expect(finding.action == .storePage(locale: "ja"))
    }

    @Test func severalAreCountedTheEmptiestFirst() throws {
        let finding = try #require(FindingRules.keywordRoom(context([(.japanese, 40), (.thai, 34), (.german, 99)]), now: .now).first)
        #expect(finding.title == "Keywords have room in 2 languages")
        #expect(finding.numbers.map(\.label) == ["Thai", "Japanese"])
        #expect(finding.numbers.map(\.value) == ["34 of 100", "40 of 100"])
        #expect(finding.action == .storePage(locale: "th"))
    }

    /// It needs no days of data: a new app gets it too.
    @Test func anAppWithoutNumbersGetsIt() {
        let dataset = AnalyticsDataset(appID: "1", appName: "Lumen")
        #expect(FindingRules.findings(dataset, context: context([(.japanese, 40)])).map(\.id) == ["keywords.room"])
    }
}
