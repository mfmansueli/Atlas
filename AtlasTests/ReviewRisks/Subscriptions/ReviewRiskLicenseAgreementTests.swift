//
//  ReviewRiskLicenseAgreementTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// App Review's checks read the license agreement where App Information
/// does, and follow what waits in Review & Push: your own text makes up for
/// a missing terms link, and going back to Apple's brings the risk back.
@MainActor
@Suite("Review risks · License agreement")
struct ReviewRiskLicenseAgreementTests {
    private typealias Fixtures = ProductRiskFixtures
    private let appID = "0450000001"
    private let builder = AppInformationChangeBuilder(appID: "0450000001", ids: AppInformationResourceIDs(appID: "0450000001", appInfoID: ""))
    private let own = CustomLicenseAgreement(text: "Our terms.", territoryIDs: ["USA"])
    private let termsID = "subscriptionTerms:termsOfUse"

    private func queued(_ live: LicenseAgreementContent, to new: CustomLicenseAgreement?) -> [PendingChange] {
        [builder.licenseAgreementChange(from: live, to: new, everywhere: 175)].compactMap(\.self)
    }

    private func risks(hasOwn: Bool) -> ReviewRisk? {
        Fixtures.risk(SubscriptionTermsCheck().run(Fixtures.facts(descriptions: ["en-US": Fixtures.noLink], eula: hasOwn)), termsID)
    }

    @Test func yourOwnWaitingCounts() {
        let changes = queued(.standard, to: own)
        #expect(ReviewRiskFactsLoader.queuesOwnAgreement(changes, appID: appID) == true)
        #expect(risks(hasOwn: true) == nil)
    }

    @Test func goingBackToApplesBringsTheRiskBack() {
        let changes = queued(LicenseAgreementContent(id: "e1", custom: own), to: nil)
        #expect(ReviewRiskFactsLoader.queuesOwnAgreement(changes, appID: appID) == false)
        #expect(risks(hasOwn: false) != nil)
    }

    @Test func aChangeThatCantGoYetSaysNothing() {
        #expect(ReviewRiskFactsLoader.queuesOwnAgreement([], appID: appID) == nil)
        let empty = queued(.standard, to: CustomLicenseAgreement(text: "", territoryIDs: ["USA"]))
        #expect(ReviewRiskFactsLoader.queuesOwnAgreement(empty, appID: appID) == nil)
    }
}
#endif
