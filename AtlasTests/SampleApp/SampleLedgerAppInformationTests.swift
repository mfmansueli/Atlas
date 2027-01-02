//
//  SampleLedgerAppInformationTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// App Information's newer answers pushed in the Sample App are Lumen's own
/// afterwards: its license agreement, streamlined purchasing and the
/// encryption declaration with its document.
@MainActor
@Suite("Sample App · ledger, App Information", .sampleStage)
struct SampleLedgerAppInformationTests {
    private let ledger = SampleLedger(folder: SampleFolder(root: nil))
    private let content = SampleAppInformationContent.lumen(versionID: nil)
    private var app: StoreApp { SampleApps.lumen }
    private var builder: AppInformationChangeBuilder {
        AppInformationChangeBuilder(appID: app.id, ids: content.ids, versionString: content.version?.versionString)
    }

    private var services: SampleAppInformationServices {
        var services = SampleAppInformationServices()
        services.ledger = ledger
        return services
    }

    @Test func aPushedLicenseIsTheApps() async throws {
        let own = CustomLicenseAgreement(text: "Our terms.", territoryIDs: ["USA", "BRA"])
        try ledger.keep(#require(builder.licenseAgreementChange(from: .standard, to: own, everywhere: 175)))
        let live = try await services.licenseAgreement(for: app)
        #expect(live.custom == own)

        // Only its text is pushed then: the countries stay.
        let text = CustomLicenseAgreement(text: "New terms.", territoryIDs: own.territoryIDs)
        try ledger.keep(#require(builder.licenseAgreementChange(from: live, to: text, everywhere: 175)))
        #expect(try await services.licenseAgreement(for: app).custom == text)

        try ledger.keep(#require(builder.licenseAgreementChange(from: LicenseAgreementContent(id: "e", custom: text), to: nil, everywhere: 175)))
        #expect(try await services.licenseAgreement(for: app) == .standard)
    }

    @Test func aPushedDeclarationIsInReviewWithItsDocument() throws {
        let answers = ExportComplianceAnswers(answers: [
            .usesEncryption: true, .isExempt: false, .proprietary: false, .thirdParty: true, .availableInFrance: true,
        ])
        let file = ChosenReviewerFile(id: "f1", fileName: "anssi.pdf", fileSize: 10, checksum: "", path: "/tmp/f1.pdf")
        try ledger.keep(#require(builder.declarationChange(
            .create(appDescription: "libsodium", answers: answers), export: content.export, document: file
        )))
        try ledger.keep(#require(builder.streamlinedPurchasingChange(from: true, to: false)))
        let pushed = ledger.applying(to: content, appID: app.id)
        #expect(pushed.export.declarations.first?.state == "IN_REVIEW")
        #expect(pushed.export.declarations.first?.document?.fileName == "anssi.pdf")
        let state = try #require(builder.declarationState(pushed.export, answers: answers, with: []))
        #expect(!state.needsNew)
        #expect(!state.isMissingSomething)
        #expect(pushed.general.streamlinedPurchasing == false)
    }
}
