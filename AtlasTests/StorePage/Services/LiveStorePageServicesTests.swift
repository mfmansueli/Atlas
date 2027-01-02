//
//  LiveStorePageServicesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The live services' summary and in-app texts against canned App Store
/// Connect JSON.
@MainActor
@Suite("LiveStorePageServices")
struct LiveStorePageServicesTests {
    private typealias Canned = StorePageCannedResponses

    private let app = StoreApp(id: "0450000001", name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")

    private func services(_ transport: FakeHTTPTransport, store: InMemoryMachineTranslationStore = InMemoryMachineTranslationStore()) -> LiveStorePageServices {
        LiveStorePageServices(
            client: AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport),
            machineTranslations: store,
            translator: FakeListingTranslator()
        )
    }

    @Test func theSummaryCountsTheEditableVersion() async throws {
        let summary = try await services(FakeHTTPTransport(Canned.lumen)).summary(for: app)
        #expect(summary.versionString == "1.4")
        #expect(summary.versionState == "Prepare for Submission")
        #expect(summary.hasEditableVersion)
        #expect(summary.localeCount == 2)
        #expect(summary.machineTranslatedCount == 0)
        #expect(summary.overLimitCount == 0)
        #expect(summary.missingCount > 0)
    }

    @Test func theSummaryCountsThisMacsMachineTranslationTags() async throws {
        let store = InMemoryMachineTranslationStore()
        store.setTags(["en-US.keywords": "diary,mood"], appID: app.id, scope: MachineTranslationScope.version("v14"))
        let summary = try await services(FakeHTTPTransport(Canned.lumen), store: store).summary(for: app)
        #expect(summary.machineTranslatedCount == 1)
    }

    @Test func inAppTextsReadTheGroupSubscriptionsAndPurchases() async throws {
        // The groups and the purchases are read side by side: answered by address.
        let transport = FakeHTTPTransport([], routes: [
            ("/subscriptionGroups/grp/versions", Canned.page([Canned.named("subscriptionGroupVersions", "gv1", #""version":1,"state":"APPROVED""#)])),
            (
                "/subscriptionGroups/grp/subscriptionGroupLocalizations",
                Canned.page([Canned.named("subscriptionGroupLocalizations", "gl-en", #""locale":"en-US","name":"Lumen Plus""#)])
            ),
            ("/subscriptionGroups/grp/subscriptions", Canned.page([Canned.named("subscriptions", "sub1", #""name":"Monthly","productId":"lumen.monthly""#)])),
            ("/apps/0450000001/subscriptionGroups", Canned.page([Canned.named("subscriptionGroups", "grp", #""referenceName":"Lumen Plus""#)])),
            ("/subscriptions/sub1/versions", Canned.page([Canned.named("subscriptionVersions", "sv2", #""version":2,"state":"PREPARE_FOR_SUBMISSION""#)])),
            ("/subscriptionVersions/sv2/localizations", Canned.page([
                Canned.named("subscriptionLocalizations", "sl-en", #""locale":"en-US","name":"Lumen Plus Monthly","description":"Unlimited photos""#),
                Canned.named("subscriptionLocalizations", "sl-de", #""locale":"de-DE","name":"Lumen Plus monatlich","description":null"#),
            ])),
            ("/inAppPurchasesV2", Canned.page([Canned.named("inAppPurchases", "iap1", #""name":"Lifetime","productId":"lumen.lifetime""#)])),
            ("/inAppPurchases/iap1/versions", CannedHTTPResponse(statusCode: 404, body: #"{"errors":[{"status":"404","code":"NOT_FOUND"}]}"#)),
            (
                "/inAppPurchases/iap1/inAppPurchaseLocalizations",
                Canned.page([Canned.named("inAppPurchaseLocalizations", "pl-en", #""locale":"en-US","name":"Lumen Lifetime","description":"Forever""#)])
            ),
        ])
        let content = try await services(transport).inAppTexts(for: app)

        #expect(transport.requests.compactMap { $0.url?.path() }.sorted() == [
            "/v1/apps/0450000001/inAppPurchasesV2",
            "/v1/apps/0450000001/subscriptionGroups",
            "/v1/subscriptionGroups/grp/subscriptionGroupLocalizations",
            "/v1/subscriptionGroups/grp/subscriptions",
            "/v1/subscriptionGroups/grp/versions",
            "/v1/subscriptionVersions/sv2/localizations",
            "/v1/subscriptions/sub1/versions",
            "/v2/inAppPurchases/iap1/inAppPurchaseLocalizations",
            "/v2/inAppPurchases/iap1/versions",
        ])
        // The group's only version is approved: its draft is made on push.
        #expect(content.editableVersions == ["lumen.monthly": "sv2"])
        #expect(content.legacyOwners == ["lumen.lifetime"])
        #expect(content.groups == [.only("grp", name: "Lumen Plus")])
        #expect(content.products.map(\.id) == ["lumen.monthly", "lumen.lifetime"])
        #expect(content.products.map(\.kind) == [.subscription, .inAppPurchase])
        #expect(content.productResourceIDs == ["lumen.monthly": "sub1", "lumen.lifetime": "iap1"])
        #expect(content.texts[.englishUS]?["group.name"] == "Lumen Plus")
        #expect(content.texts[.german]?["lumen.monthly.name"] == "Lumen Plus monatlich")
        #expect(content.texts[.german]?["lumen.monthly.description"] == nil)
        #expect(content.localizationID(owner: "lumen.monthly", locale: .german) == "sl-de")
        #expect(content.localizationID(owner: InAppTextGroup.onlyKey, locale: .englishUS) == "gl-en")
        #expect(content.localizationID(owner: InAppTextGroup.onlyKey, locale: .german) == nil)
    }

    @Test("An app with two subscription groups shows both, each with its own subscriptions")
    func inAppTextsReadEveryGroup() async throws {
        let transport = FakeHTTPTransport([], routes: [
            (
                "/subscriptionGroups/grp/versions",
                Canned.page([Canned.named("subscriptionGroupVersions", "gv1", #""version":1,"state":"PREPARE_FOR_SUBMISSION""#)])
            ),
            (
                "/subscriptionGroupVersions/gv1/localizations",
                Canned.page([Canned.named("subscriptionGroupLocalizations", "gl-en", #""locale":"en-US","name":"Lumen Plus""#)])
            ),
            ("/subscriptionGroups/grp/subscriptions", Canned.page([Canned.named("subscriptions", "sub1", #""name":"Monthly","productId":"lumen.monthly""#)])),
            ("/subscriptionGroups/fam/versions", Canned.page([Canned.named("subscriptionGroupVersions", "fv1", #""version":1,"state":"APPROVED""#)])),
            (
                "/subscriptionGroups/fam/subscriptionGroupLocalizations",
                Canned.page([Canned.named("subscriptionGroupLocalizations", "fl-en", #""locale":"en-US","name":"Lumen Family""#)])
            ),
            (
                "/subscriptionGroups/fam/subscriptions",
                Canned.page([Canned.named("subscriptions", "sub2", #""name":"Monthly","productId":"lumen.family.monthly""#)])
            ),
            ("/apps/0450000001/subscriptionGroups", Canned.page([
                Canned.named("subscriptionGroups", "grp", #""referenceName":"Lumen Plus""#),
                Canned.named("subscriptionGroups", "fam", #""referenceName":"Family""#),
            ])),
            ("/versions", Canned.page([])),
            (
                "/subscriptions/sub1/subscriptionLocalizations",
                Canned.page([Canned.named("subscriptionLocalizations", "sl-en", #""locale":"en-US","name":"Plus Monthly","description":"Unlimited photos""#)])
            ),
            (
                "/subscriptions/sub2/subscriptionLocalizations",
                Canned.page([Canned.named("subscriptionLocalizations", "fsl-en", #""locale":"en-US","name":"Family Monthly","description":"For six people""#)])
            ),
            ("/inAppPurchasesV2", Canned.page([])),
        ])
        let content = try await services(transport).inAppTexts(for: app)
        #expect(content.groups.map(\.id) == ["group:grp", "group:fam"])
        #expect(content.texts[.englishUS]?["group:grp.name"] == "Lumen Plus")
        #expect(content.texts[.englishUS]?["group:fam.name"] == "Lumen Family")
        #expect(content.localizationID(owner: "group:fam", locale: .englishUS) == "fl-en")
        #expect(content.editableVersions == ["group:grp": "gv1"])
        #expect(content.products.map(\.groupID) == ["group:grp", "group:fam"])
        let matrix = content.matrix(primaryLocale: .englishUS, locales: [.englishUS])
        #expect(matrix.columns.map(\.title) == [
            "Lumen Plus · group name", "Lumen Plus · Monthly · name", "Lumen Plus · Monthly · description",
            "Family · group name", "Family · Monthly · name", "Family · Monthly · description",
        ])
    }

    @Test func anAppWithoutSubscriptionsOrPurchasesIsEmpty() async throws {
        let transport = FakeHTTPTransport([Canned.page([]), Canned.page([])])
        let content = try await services(transport).inAppTexts(for: app)
        #expect(content.isEmpty)
    }
}
