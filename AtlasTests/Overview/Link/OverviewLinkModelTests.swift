//
//  OverviewLinkModelTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// README-DS §19: the link sheet opens the address as App Review does, and
/// saves only one that opens.
@MainActor
@Suite("Overview · Fix the link")
struct OverviewLinkModelTests {
    private struct Probe: ReviewRiskURLProbing {
        var statuses: [String: ReviewRiskURLStatus] = [:]
        func probe(_ url: URL) async -> ReviewRiskURLStatus {
            statuses[url.absoluteString] ?? .unreachable("timed out")
        }
    }

    private func model(_ statuses: [String: ReviewRiskURLStatus] = [:]) throws -> OverviewLinkModel {
        try OverviewLinkModel(fix: #require(OverviewLinkFix(OverviewTestSupport.privacyLinkRisk())), probe: Probe(statuses: statuses))
    }

    @Test func itOpensOnTheBrokenAddressAndCantSaveIt() async throws {
        let model = try model(["https://alba.example/privacy": .httpError(404)])
        #expect(model.text == "https://alba.example/privacy")
        #expect(!model.canSave)
        await model.checkAddress(after: .zero)
        #expect(model.check == .notFound)
        #expect(model.line == "This page doesn’t open. Check the address.")
        #expect(!model.canSave)
    }

    @Test func anAddressThatOpensCanBeSaved() async throws {
        let model = try model(["https://alba.example/privacy-policy": .opens])
        model.text = " alba.example/privacy-policy "
        #expect(model.address == "https://alba.example/privacy-policy", "https goes without saying")
        await model.checkAddress(after: .zero)
        #expect(model.check == .opens)
        #expect(model.canSave)
    }

    @Test(arguments: ["alba", "ftp://alba.example/a", "https://"])
    func whatIsntAWebAddressIsNotOpened(_ text: String) async throws {
        let model = try model()
        model.text = text
        await model.checkAddress(after: .zero)
        #expect(model.check == .notAnAddress)
    }

    @Test func noAnswerAndNothingTypedHaveTheirOwnWords() async throws {
        let model = try model()
        await model.checkAddress(after: .zero)
        #expect(model.check == .noAnswer)
        model.text = "  "
        await model.checkAddress(after: .zero)
        #expect(model.check == .none)
        #expect(model.line.isEmpty)
    }

    @Test func onlyABrokenLinkFieldIsFixedInTheSheet() {
        typealias Support = OverviewTestSupport
        #expect(OverviewLinkFix(Support.whatsNewRisk()) == nil)
        #expect(OverviewLinkFix(Support.risk(.links, "supportURL.missing", arguments: ["field": "supportURL"])) == nil)
        let inText = Support.risk(.links, "broken.https://a.example", arguments: ["field": ListingField.description.rawValue])
        #expect(OverviewLinkFix(inText) == nil, "a link inside the description is fixed in the text")
        let support = Support.risk(.links, "broken.https://a.example", arguments: ["field": ListingField.supportURL.rawValue])
        #expect(OverviewLinkFix(support)?.sheetTitle == "Fix the Support link")
        #expect(OverviewLinkFix(support)?.fixedRow.title == "The Support link opens")
    }
}
