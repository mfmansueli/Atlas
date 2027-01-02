//
//  LicenseAgreementChangeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The license agreement's one change: your own made, changed or taken
/// away, with what undoes each and what App Store Connect gets.
@Suite("License agreement · change")
struct LicenseAgreementChangeTests {
    private typealias Support = AppInformationTestSupport
    private let builder = AppInformationTestSupport.builder
    private let own = CustomLicenseAgreement(text: "Our terms.", territoryIDs: ["USA", "BRA"])
    private var live: LicenseAgreementContent { LicenseAgreementContent(id: "eula-1", custom: own) }

    private func change(_ live: LicenseAgreementContent, to new: CustomLicenseAgreement?) -> PendingChange? {
        builder.licenseAgreementChange(from: live, to: new, everywhere: 175)
    }

    private func document(_ request: PushRequest?) -> LicenseAgreementWriteDocument? {
        request.flatMap(LicenseAgreementWriteDocument.init)
    }

    @Test func yourOwnIsMadeWithTheAppAndItsCountries() throws {
        let change = try #require(change(.standard, to: own))
        let request = try #require(change.requests.first)
        #expect(request.method == .post)
        #expect(request.path == "/v1/endUserLicenseAgreements")
        #expect(Support.relationshipID(request, "app") == Support.appID)
        #expect(document(request)?.text == "Our terms.")
        #expect(document(request)?.data.relationships?.territories?.data.map(\.id) == ["BRA", "USA"])
        #expect(document(request)?.data.relationships?.territories?.data.first?.type == "territories")
        #expect(change.oldValue == "Apple’s standard agreement")
        #expect(change.newValue == "Our terms.")
        #expect(change.title == "License agreement · 2 countries")
        #expect(change.restoreRequests == [LicenseAgreementRemoval(appID: Support.appID).request])
        #expect(change.conflictCheck?.expected == nil)
        #expect(change.conflictCheck?.missingIsEmpty == true)
    }

    @Test func onlyWhatChangedIsSent() throws {
        let text = try #require(change(live, to: CustomLicenseAgreement(text: "New terms.", territoryIDs: own.territoryIDs)))
        #expect(text.requests.map(\.method) == [.patch])
        #expect(text.requests.map(\.path) == ["/v1/endUserLicenseAgreements/eula-1"])
        #expect(document(text.requests.first)?.text == "New terms.")
        #expect(document(text.requests.first)?.territoryIDs == nil)
        #expect(document(text.restoreRequests.first)?.text == "Our terms.")

        let countries = try #require(change(live, to: CustomLicenseAgreement(text: own.text, territoryIDs: ["USA"])))
        #expect(document(countries.requests.first)?.text == nil)
        #expect(document(countries.requests.first)?.territoryIDs == ["USA"])
        #expect(document(countries.restoreRequests.first)?.territoryIDs == ["USA", "BRA"])
        #expect(countries.oldValue == "2 countries")
        #expect(countries.newValue == "1 country")
    }

    @Test func goingBackToApplesCanBeUndone() throws {
        let change = try #require(change(live, to: nil))
        #expect(change.requests.map(\.method) == [.delete])
        #expect(change.newValue == "Apple’s standard agreement")
        #expect(change.restoreRequests.map(\.method) == [.post])
        #expect(document(change.restoreRequests.first)?.territoryIDs == own.territoryIDs)
        #expect(change.conflictCheck?.expected == "Our terms.")
    }

    @Test func nothingNewIsNoChange() {
        #expect(change(live, to: own) == nil)
        #expect(change(.standard, to: nil) == nil)
    }

    @Test func itWaitsForATextAndACountry() {
        #expect(change(.standard, to: CustomLicenseAgreement(text: " \n", territoryIDs: ["USA"]))?.blockedReason != nil)
        #expect(change(.standard, to: CustomLicenseAgreement(text: "Terms", territoryIDs: []))?.blockedReason != nil)
        #expect(change(.standard, to: own)?.blockedReason == nil)
    }

    @Test func theQueueReadsBack() throws {
        let countries = try #require(change(live, to: CustomLicenseAgreement(text: own.text, territoryIDs: ["USA"])))
        #expect(builder.licenseAgreement(own, with: [countries]) == CustomLicenseAgreement(text: "Our terms.", territoryIDs: ["USA"]))
        let back = try #require(change(live, to: nil))
        #expect(builder.licenseAgreement(own, with: [back]) == nil)
        #expect(builder.queuedLicenseAgreement(over: own, in: [back]) == .standard)
        #expect(builder.licenseAgreement(own, with: []) == own)
    }

    @Test(arguments: [("<b>Terms</b>", true), ("Line one<br/>two", true), ("a < b and c > d", false)])
    func tagsAreFound(text: String, hasHTML: Bool) {
        #expect(CustomLicenseAgreement(text: text, territoryIDs: []).hasHTML == hasHTML)
    }

    @Test func everyCountryIsSaidOnce() {
        #expect(AppInformationChangeBuilder.countries(175, of: 175) == "Every country")
        #expect(AppInformationChangeBuilder.countries(3, of: 175) == "3 countries")
    }
}
