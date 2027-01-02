//
//  LicenseAgreementViewModelTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// General's license agreement on the sample: read when the page shows,
/// edited into one change, and back to Apple's only after asking.
@MainActor
@Suite("License agreement · view model")
struct LicenseAgreementViewModelTests {
    private let queue = ChangeQueue()
    private let app = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")
    private let license = SampleAppInformationContent.license

    private func loaded(_ license: CustomLicenseAgreement? = nil, error: AppStoreConnectError? = nil) async -> AppInformationViewModel {
        var services = SampleAppInformationServices()
        services.lumenLicense = license
        services.licenseError = error
        let model = AppInformationViewModel(app: app, services: services, queue: queue)
        await model.load()
        await model.loadLicenseAgreementIfNeeded()
        return model
    }

    @Test func applesIsTheStart() async {
        let model = await loaded()
        #expect(model.licenseAgreement.value?.content == .standard)
        #expect(model.licenseAgreement.value?.territories.isEmpty == false)
        #expect(model.customLicense == nil)
        #expect(model.queuedLicenseChange == nil)
    }

    @Test func yourOwnWaitsForItsText() async {
        let model = await loaded()
        model.useOwnLicense()
        #expect(model.queuedLicenseChange?.isBlocked == true)
        #expect(!model.pageStatus(for: .general).isReady)
        #expect(model.customLicense?.territoryIDs.count == model.licenseAgreement.value?.territories.count)
        model.setLicenseText("Our terms.")
        #expect(model.queuedLicenseChange?.isBlocked == false)
        #expect(model.needsYouCount(on: .general) == 0)
        model.setLicenseCountries(["USA"])
        #expect(model.customLicense == CustomLicenseAgreement(text: "Our terms.", territoryIDs: ["USA"]))
        #expect(queue.changes.count == 1)
    }

    @Test func anEmptyOneGoesWithoutAsking() async {
        let model = await loaded()
        model.useOwnLicense()
        model.askForStandardLicense()
        #expect(!model.confirmsStandardAgreement)
        #expect(queue.changes.isEmpty)
    }

    @Test func goingBackAsksFirst() async {
        let model = await loaded(license)
        model.askForStandardLicense()
        #expect(model.confirmsStandardAgreement)
        #expect(queue.changes.isEmpty)
        model.useStandardLicense()
        #expect(model.customLicense == nil)
        #expect(model.queuedLicenseChange?.requests.map(\.method) == [.delete])
        // Your own again is App Store Connect's: nothing to push.
        model.useOwnLicense()
        #expect(model.customLicense == license)
        #expect(queue.changes.isEmpty)
    }

    @Test func aFailedReadSaysSoAndTriesAgain() async {
        let model = await loaded(error: .server(statusCode: 500, code: "UNEXPECTED_ERROR", detail: nil))
        guard case .failed = model.licenseAgreement else {
            Issue.record("expected a failure")
            return
        }
        #expect(model.licenseAgreementErrorLine?.contains("endUserLicenseAgreement") == true)
        model.useOwnLicense()
        #expect(queue.changes.isEmpty)
    }

    @Test func anAssistantsIsAcceptedOrDismissed() async throws {
        let model = await loaded()
        let state = try #require(model.licenseAgreement.value)
        var change = try #require(model.builder.licenseAgreementChange(
            from: state.content, to: license, everywhere: state.territories.count, source: .assistant(client: "Claude Code")
        ))
        change.awaitingAcceptance = "Read it."
        queue.upsert(change)
        #expect(model.queuedLicenseChange?.isBlocked == true)
        model.acceptLicense()
        #expect(model.queuedLicenseChange?.isBlocked == false)
        model.revertLicense()
        #expect(model.customLicense == nil)
    }
}
#endif
