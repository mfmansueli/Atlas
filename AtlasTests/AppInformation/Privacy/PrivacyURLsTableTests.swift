//
//  PrivacyURLsTableTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The Privacy URLs tab's table: the Privacy Policy URL's edits are Store
/// Page's own changes (same id, same write), the User Privacy Choices URL's
/// are App Information's, and queued edits show on top of App Store
/// Connect's values.
@Suite("PrivacyURLsTable")
struct PrivacyURLsTableTests {
    private let appID = AppInformationTestSupport.appID
    private let content = PrivacyURLsContent(
        appInfoID: "info-next",
        primaryLocale: .englishUS,
        locales: [
            PrivacyURLsLocale(locale: .englishUS, localizationID: "loc-en", policyURL: "https://lumen.example/privacy", choicesURL: "https://lumen.example/choices"),
            PrivacyURLsLocale(locale: .frenchCanada, localizationID: "loc-frca"),
            PrivacyURLsLocale(locale: .german, localizationID: "loc-de", policyURL: "https://lumen.example/privacy"),
        ]
    )

    private func table(_ changes: [PendingChange] = []) -> PrivacyURLsTable {
        PrivacyURLsTable(appID: appID, content: content, changes: changes)
    }

    @Test func aPolicyURLEditIsStorePagesOwnChange() throws {
        let (id, change) = table().policyChange(.frenchCanada, to: " https://lumen.example/fr/confidentialite ")
        #expect(id == "storePage.\(appID).appInfo.info-next.fr-CA.privacyPolicyUrl")
        let storePage = ListingChangeBuilder(appID: appID, ids: ListingResourceIDs(versionID: "v14", appInfoID: "info-next"), versionString: "1.4")
        #expect(id == storePage.changeID(for: ListingFieldKey(.frenchCanada, .privacyPolicyURL)))
        let queued = try #require(change)
        #expect(queued.section == .storePage)
        #expect(queued.newValue == "https://lumen.example/fr/confidentialite")
        let request = try #require(queued.requests.first)
        #expect(request.path == "/v1/appInfoLocalizations/loc-frca")
        #expect(AppInformationTestSupport.attributes(request)["privacyPolicyUrl"] as? String == "https://lumen.example/fr/confidentialite")
    }

    @Test func queuedEditsShowOnTopAndGoAwayWhenUndone() throws {
        let change = try #require(table().policyChange(.frenchCanada, to: "https://lumen.example/fr").change)
        let edited = table([change])
        #expect(edited.policyURL(.frenchCanada) == "https://lumen.example/fr")
        #expect(edited.isPolicyPending(.frenchCanada))
        #expect(!edited.isPolicyPending(.german))
        #expect(edited.policyCount == 3)
        #expect(edited.missingPolicyLocales.isEmpty)
        #expect(edited.policyChange(.frenchCanada, to: "").change == nil)
    }

    @Test func aChoicesURLIsAnAppInformationChange() throws {
        let (id, change) = table().choicesChange(.german, to: "https://lumen.example/de/choices")
        #expect(id == "appInformation.\(appID).appPrivacy.choices.de-DE")
        let queued = try #require(change)
        #expect(queued.section == .appInformation)
        #expect(queued.blockedReason == nil)
        let request = try #require(queued.requests.first)
        #expect(request.path == "/v1/appInfoLocalizations/loc-de")
        #expect(AppInformationTestSupport.attributes(request)["privacyChoicesUrl"] as? String == "https://lumen.example/de/choices")

        let edited = table([queued])
        #expect(edited.choicesURL(.german) == "https://lumen.example/de/choices")
        #expect(edited.isChoicesPending(.german))
        #expect(edited.choicesCount == 2)
        #expect(edited.choicesChange(.german, to: "").change == nil)
    }

    @Test func clearingAChoicesURLIsAllowedButAnInvalidOneIsBlocked() throws {
        let cleared = try #require(table().choicesChange(.englishUS, to: "").change)
        #expect(cleared.blockedReason == nil)
        let invalid = try #require(table().choicesChange(.englishUS, to: "lumen.example/choices").change)
        #expect(invalid.blockedReason != nil)
    }

    @Test func theProblemsAndCoverage() {
        let table = table()
        #expect(table.policyProblem(.frenchCanada) == "Required")
        #expect(table.policyProblem(.englishUS) == nil)
        #expect(table.choicesProblem(.frenchCanada) == nil)
        #expect(table.policyCount == 2)
        #expect(table.choicesCount == 1)
        #expect(table.missingPolicyLocales == [.frenchCanada])
        let summary = AppInformationSummary.PrivacyURLs(table: table)
        #expect(summary == AppInformationSummary.PrivacyURLs(localeCount: 3, policyCount: 2, choicesCount: 1))
        #expect(summary.missingPolicyCount == 1)
    }

    // MARK: - Apple TV

    private func tvTable(_ changes: [PendingChange] = []) -> PrivacyURLsTable {
        var content = content
        content.hasTVOS = true
        content.locales[0].tvPolicyText = "Lumen keeps your journal on your device."
        return PrivacyURLsTable(appID: appID, content: content, changes: changes)
    }

    @Test func theAppleTVTextIsOneChangePerLanguage() throws {
        let (id, change) = tvTable().tvPolicyChange(.german, to: "  Lumen speichert alles auf deinem Gerät.\n\nFragen? privacy@lumen.example\n")
        #expect(id == "appInformation.\(appID).appPrivacy.tvPolicy.de-DE")
        let queued = try #require(change)
        #expect(queued.blockedReason == nil)
        let request = try #require(queued.requests.first)
        #expect(request.path == "/v1/appInfoLocalizations/loc-de")
        let sent = AppInformationTestSupport.attributes(request)
        #expect(sent.keys.sorted() == ["privacyPolicyText"])
        #expect(sent["privacyPolicyText"] as? String == "Lumen speichert alles auf deinem Gerät.\n\nFragen? privacy@lumen.example")

        let edited = tvTable([queued])
        #expect(edited.isTVPolicyPending(.german))
        #expect(edited.missingTVPolicyLocales == [.frenchCanada])
        #expect(edited.tvPolicyCount == 2)
        #expect(edited.tvPolicyChange(.german, to: "").change == nil, "Back to what App Store Connect has")
    }

    @Test func appleRequiresTheAppleTVTextInEveryLanguage() throws {
        let table = tvTable()
        #expect(table.missingTVPolicyLocales == [.frenchCanada, .german])
        #expect(table.tvPolicyProblem(.german) == "Required")
        #expect(table.tvPolicyProblem(.englishUS) == nil)
        #expect(AppInformationSummary.PrivacyURLs(table: table).missingTVPolicyCount == 2)
        let emptied = try #require(table.tvPolicyChange(.englishUS, to: " ").change)
        #expect(emptied.blockedReason == "Apple requires this text from tvOS apps.")
    }

    @Test func anAppWithoutTVOSHasNone() {
        #expect(table().missingTVPolicyLocales.isEmpty)
        #expect(table().tvPolicyCount == 0)
        #expect(table().tvPolicyProblem(.german) == nil)
        #expect(table().tvPolicyChange(.german, to: "Text").change == nil)
    }

    @Test func anInvalidPolicyURLSaysWhy() throws {
        let change = try #require(table().policyChange(.german, to: "lumen.example").change)
        #expect(table([change]).policyProblem(.german) == ListingBlockReason.invalidURL.message)
    }
}
