//
//  OffSaleNextUpTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Next up's lines for the countries where something the person can give
/// Apple keeps the app off sale.
@MainActor
@Suite("Next up · not on sale")
struct OffSaleNextUpTests {
    private let context = NextUpContext(appID: "lumen", appName: "Lumen", primaryLocale: nil, now: AgeRatingDeadlineTests.day(12, 30, 2026))

    @Test func onlyWhatThePersonCanFixIsListed() throws {
        let entries = OffSaleNextUpSource(notices: [
            OffSaleNotice(reason: .brazilTaxForm, territoryIDs: ["BRA"]), OffSaleNotice(reason: .gambling, territoryIDs: ["QAT", "KWT"]),
        ]).entries(in: context)
        #expect(entries.map(\.title) == ["Not on sale in Brazil"])
        #expect(try #require(entries.first).row.action == .destination(.section(.appInformation, .openAppInformationPage(.appCompliance))))
    }

    @Test func theMissingRatingIsSaidOnce() {
        let notices = [OffSaleNotice(reason: .missingRating, territoryIDs: ["USA", "DEU"])]
        #expect(OffSaleNextUpSource(notices: notices).entries(in: context).count == 1)
        #expect(OffSaleNextUpSource(notices: notices, hidesMissingRating: true).entries(in: context).isEmpty)
    }

    @Test func beforeAppComplianceWasOpenedTheSummarySaysIt() async {
        var services = WorkspaceServices.debug
        var information = SampleAppInformationServices()
        information.lumenCompliance = SampleAppInformationContent.complianceOffSale
        services.appInformation = information
        let summaries = AppSummaryStore(services: services)
        let reader = OffSaleReader(summaries: summaries)
        #expect(reader.notices(for: DebugFixtures.AppID.lumen).isEmpty)
        await summaries.load(StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US"))
        #expect(reader.notices(for: DebugFixtures.AppID.lumen).map(\.reason) == [.gameNumberMissing, .brazilTaxForm, .ageRating])
        #expect(reader.notices(for: "another").isEmpty)
    }
}
#endif
