//
//  ReviewRiskQueueStampTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The mark kept with a report: another one only when the checks would
/// read something else.
@MainActor
@Suite("App Review risks · queue stamp")
struct ReviewRiskQueueStampTests {
    private func change(
        _ id: String = "storePage.app1.version.v2.de-DE.whatsNew", section: AppWorkspaceSection = .storePage, to value: String = "Neu",
        source: ChangeSource = .you, body: String = #"{"data":{"id":"vl-de","type":"appStoreVersionLocalizations"}}"#
    ) -> PendingChange {
        PendingChange(
            id: id, appID: "app1", section: section, group: "Group", title: "Title", oldValue: "", newValue: value, source: source,
            requests: [PushRequest(method: .patch, path: "/v1/appStoreVersionLocalizations/vl-de", body: Data(body.utf8))]
        )
    }

    private func stamp(_ changes: [PendingChange], _ answers: ComplianceAnswers = ComplianceAnswers()) -> String {
        ReviewRiskQueueStamp.make(changes: changes, compliance: answers)
    }

    @Test func theSameContentHasTheSameMark() {
        let name = change("storePage.app1.appInfo.info.de-DE.name")
        #expect(stamp([change(), name]) == stamp([name, change()]))
        #expect(stamp([change()]) == stamp([change(source: .assistant(client: "Claude Code"))]), "who wrote it isn't checked")
        let reordered = change(body: #"{"data":{"type":"appStoreVersionLocalizations","id":"vl-de"}}"#)
        #expect(stamp([change()]) == stamp([reordered]), "JSON keys have no order")
    }

    @Test func anotherTextOrAnswerHasAnother() {
        #expect(stamp([]) != stamp([change()]))
        #expect(stamp([change()]) != stamp([change(to: "Neuer")]))
        #expect(stamp([]) != stamp([], ComplianceAnswers(needsSecurityAssessment: false)))
        #expect(stamp([], ComplianceAnswers(declared: [.medicalDevice])) != stamp([], ComplianceAnswers(declared: [.securityAssessment])))
        let rules = ComplianceRule.allCases
        let declared = stamp([], ComplianceAnswers(declared: Set(rules)))
        #expect(declared == stamp([], ComplianceAnswers(declared: Set(rules.reversed()))), "a set has no order")
    }

    @Test func pricesDontChangeIt() {
        let price = change("price.sub.BRA", section: .subscriptionPricing)
        #expect(!ReviewRiskQueueStamp.isRead(price))
        #expect(stamp([price]) == stamp([]))
    }

    /// Pricing takes countries off sale too, and China's declarations are
    /// only for apps sold there.
    @Test func chinaTakenOffSaleInPricingDoes() {
        #expect(ReviewRiskQueueStamp.isRead(change("appAvailability.app1.CHN", section: .subscriptionPricing)))
        #expect(!ReviewRiskQueueStamp.isRead(change("appAvailability.app1.BRA", section: .subscriptionPricing)))
    }

    @Test func aReportSavedBeforeTheMarkStillLoads() throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let saved = #"{"lastReport":{"appID":"app1","appName":"Lumen","checkedAt":"2026-12-30T10:00:00Z","risks":[],"notChecked":[],"dismissedCount":0}}"#
        let entry = try decoder.decode(ReviewRiskLedgerEntry.self, from: Data(saved.utf8))
        #expect(entry.lastReport?.appID == "app1")
        #expect(entry.lastReport?.updatedAt == nil)
        #expect(entry.queueStamp == nil)
    }
}
