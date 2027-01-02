//
//  LiveAppInformationServicesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The live services against canned App Store Connect JSON: the pages, the
/// accessibility declarations, the privacy URLs and the summary. Nothing
/// reaches the network, and worksheets stay in memory.
@MainActor
@Suite("LiveAppInformationServices", .timeLimit(.minutes(5)))
struct LiveAppInformationServicesTests {
    private typealias Canned = AppInformationCannedResponses
    private let app = AppInformationTestSupport.app

    private func services(_ changes: [Canned.Read: CannedHTTPResponse] = [:]) -> LiveAppInformationServices {
        services(FakeHTTPTransport([], routes: Canned.routes(changes)))
    }

    private func services(_ transport: any HTTPTransport) -> LiveAppInformationServices {
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        client.readRetry = .never
        return LiveAppInformationServices(
            client: client,
            notes: InMemoryAppInformationNotesStore(),
            privacy: InMemoryPrivacyWorksheetStore(),
            secrets: InMemorySecretStore()
        )
    }

    @Test func thePagesReadTheEditableVersionAndTheAppInfoBeingPrepared() async throws {
        let transport = FakeHTTPTransport([], routes: Canned.routes())
        let content = try await services(transport).content(for: app, versionID: nil)

        #expect(content.version?.id == "v14")
        #expect(content.ids.appInfoID == "info-next")
        #expect(content.ids.ageRatingDeclarationID == "age-1")
        #expect(content.ids.reviewDetailID == "review-1")
        #expect(content.general.primaryCategory == "LIFESTYLE")
        #expect(content.general.secondaryCategory == nil)
        #expect(content.general.contentRights == .doesNotUseThirdPartyContent)
        #expect(content.general.copyright == "© 2026 Northpier Studio")
        #expect(content.general.release == .afterApproval)
        #expect(content.ageRating.currentRating == "9+")
        #expect(content.ageRating.territories?.title(in: .brazil) == "10+")
        #expect(content.ageRating.territories?.exceptions.map(\.title) == ["13+"])
        #expect(content.ageRating.answers[.wellness] == .affirmative)
        #expect(!content.ageRating.isAnswered(.messaging))
        #expect(content.ageRating.override == nil)
        #expect(content.review.firstName == "Ana")
        #expect(content.review.isComplete)
        #expect(content.export.buildID == "b42")
        #expect(content.export.usesNonExemptEncryption == false)
        #expect(content.export.declaredAnswers?[.availableInFrance] == true)

        let paths = transport.requests.compactMap(\.url?.path)
        #expect(paths.count == 9, "Nothing twice")
        #expect(Set(paths) == [
            "/v1/apps/0450000001/appStoreVersions", "/v1/apps/0450000001/appInfos", "/v1/appInfos/info-next", "/v1/apps/0450000001",
            "/v1/appInfos/info-next/ageRatingDeclaration", "/v1/appStoreVersions/v14/appStoreReviewDetail",
            "/v1/appStoreVersions/v14/build", "/v1/appEncryptionDeclarations", "/v1/appInfos/info-next/territoryAgeRatings",
        ])
        #expect(transport.requests.allSatisfy { $0.httpMethod == "GET" })
        let declarations = transport.requests.compactMap(\.url).first { $0.path() == "/v1/appEncryptionDeclarations" }
        let components = try #require(declarations.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) })
        #expect(components.queryItems?.contains(URLQueryItem(name: "filter[app]", value: "0450000001")) == true)
    }

    /// The declaration's document comes in the same answer.
    @Test func theDeclarationsDocumentAndStreamlinedPurchasingAreRead() async throws {
        let declarations = CannedHTTPResponse(body: #"""
        {"data":[{"type":"appEncryptionDeclarations","id":"e1","attributes":{"appEncryptionDeclarationState":"IN_REVIEW",\#
        "containsProprietaryCryptography":false,"containsThirdPartyCryptography":true,"availableOnFrenchStore":true},\#
        "relationships":{"appEncryptionDeclarationDocument":{"data":{"type":"appEncryptionDeclarationDocuments","id":"d1"}}}},\#
        {"type":"appEncryptionDeclarations","id":"e2","attributes":{}}],\#
        "included":[{"type":"appEncryptionDeclarationDocuments","id":"d1","attributes":{"fileName":"ccats.pdf","fileSize":1000,\#
        "assetDeliveryState":{"state":"COMPLETE"}}}]}
        """#)
        let app = Canned.single(#"{"type":"apps","id":"0450000001","attributes":{"streamlinedPurchasingEnabled":false}}"#)
        let content = try await services([.encryptionDeclarations: declarations, .app: app]).content(for: self.app, versionID: nil)
        #expect(content.export.declarations.map(\.state) == ["IN_REVIEW", nil])
        let document = EncryptionDocument(id: "d1", fileName: "ccats.pdf", fileSize: 1000, state: "COMPLETE")
        #expect(content.export.declarations.map(\.document) == [document, nil])
        #expect(content.general.streamlinedPurchasing == false)
    }

    /// What doesn't need another answer is asked before any comes; the rest
    /// follows as soon as what it needs is there.
    @Test func whatDoesntDependOnSomethingElseIsReadAtTheSameTime() async throws {
        let transport = HeldHTTPTransport(routes: Canned.routes())
        let services = services(transport)
        async let content = services.content(for: app, versionID: nil)
        await HeldHTTPTransport.until { transport.arrived == 4 }
        #expect(transport.requests.isEmpty, "Nothing was answered yet")
        transport.open()
        #expect(try await content.version?.id == "v14")
        #expect(transport.requests.count == 9)
    }

    /// The window's has a limit: an app's summary, page and the next app's
    /// summary never go all at once.
    @Test func atMostAFewReadsGoAtOnce() async throws {
        let transport = HeldHTTPTransport(routes: Canned.routes())
        let client = services(transport).client.limited(to: AppStoreConnectReadSlots(count: 3))
        let services = LiveAppInformationServices(client: client)
        async let content = services.content(for: app, versionID: nil)
        async let accessibility = services.accessibility(for: app)
        async let compliance = services.compliance(for: app)
        // Versions, app infos, the app, declarations, accessibility and
        // availability; the versions both ask are one.
        await HeldHTTPTransport.until { transport.arrived == 3 && services.client.reads.waitingCount == 8 }
        transport.open()
        _ = try await (content, accessibility, compliance)
        #expect(transport.mostRunning == 3)
    }

    /// Several can fail at once: the page's error doesn't depend on which
    /// answer came first.
    @Test func whenSeveralFailTheFirstAskedIsTheError() async {
        let boom = CannedHTTPResponse(statusCode: 500, body: #"{"errors":[{"status":"500","code":"UNEXPECTED_ERROR","title":"x","detail":"Boom"}]}"#)
        let refused = CannedHTTPResponse(statusCode: 401, body: "{}")
        await #expect(throws: AppStoreConnectError.unauthorized) {
            try await services([.versions: refused, .app: boom, .encryptionDeclarations: boom]).content(for: app, versionID: nil)
        }
        await #expect(throws: AppStoreConnectError.unauthorized) {
            try await services([.appInfoDetail: refused, .build: boom, .encryptionDeclarations: boom]).content(for: app, versionID: nil)
        }
    }

    /// Only the page's second opinion: without it the app info's stands.
    @Test func countryRatingsThatDontLoadLeaveTheAppInfosRating() async throws {
        let content = try await services([.territoryAgeRatings: Canned.notFound]).content(for: app, versionID: nil)
        #expect(content.ageRating.currentRating == "9+")
        #expect(content.ageRating.territories == nil)
    }

    @Test func aVersionWithoutReviewDetailsOrBuildStillLoads() async throws {
        let content = try await services([.reviewDetail: Canned.notFound, .build: Canned.notFound]).content(for: app, versionID: nil)
        #expect(content.ids.reviewDetailID == nil)
        #expect(content.review == AppReviewValues())
        #expect(content.export.buildID == nil)
    }

    @Test func encryptionDeclarationsThatCantBeFoundLeaveOnlyTheDeclaredAnswersOut() async throws {
        let content = try await services([.encryptionDeclarations: Canned.notFound]).content(for: app, versionID: nil)
        #expect(content.export.buildID == "b42")
        #expect(content.export.declaredAnswers == nil)
        #expect(content.review.firstName == "Ana")
    }

    @Test func accessibilityLeavesOutReplacedDeclarationsAndKnowsWhatsLive() async throws {
        let content = try await services([.versions: Canned.versionsWithVision]).accessibility(for: app)
        #expect(content.declarations.map(\.id) == ["d1", "d2", "d3"])
        #expect(content.declaration(for: .iPhone, state: .published)?.answer.features == [.voiceOver, .largerText])
        #expect(content.families == [.iPhone, .iPad, .appleWatch, .vision])
        #expect(content.liveFamilies == [.iPhone, .iPad, .appleWatch])
        #expect(content.accessibilityURL == "https://lumen.example/accessibility")
        #expect(content.upcomingVersion == "1.4")
    }

    @Test func theSummaryHasTheRatingAppReviewTheWorksheetAndThePrivacyURLs() async throws {
        let summary = try await services().summary(for: app)
        #expect(summary.ageRating == "9+")
        #expect(summary.isAppReviewComplete)
        #expect(summary.privacy.status == .notStarted)
        #expect(summary.privacyURLs == AppInformationSummary.PrivacyURLs(localeCount: 3, policyCount: 2, choicesCount: 1))
        #expect(summary.offSale == [OffSaleNotice(reason: .brazilTaxForm, territoryIDs: ["BRA"])])
        #expect(Set(summary.unansweredAgeRating).isSuperset(of: AgeRatingDeadline.questions))
    }

    /// Before the first release nothing is on sale: the countries aren't
    /// read.
    @Test func aFirstVersionsSummaryDoesntReadTheCountries() async throws {
        let first = Canned.page([Canned.version("v10", "1.0", state: "PREPARE_FOR_SUBMISSION")])
        let transport = FakeHTTPTransport([], routes: Canned.routes([.versions: first]))
        let summary = try await services(transport).summary(for: app)
        #expect(summary.offSale.isEmpty)
        #expect(!transport.requests.contains { $0.url?.path.contains("ppAvailabilit") == true })
    }

    @Test func privacyURLsThatDontLoadLeaveTheSummaryWithoutThem() async throws {
        let summary = try await services([.localizations: Canned.notFound]).summary(for: app)
        #expect(summary.ageRating == "9+")
        #expect(summary.privacyURLs == nil)
    }

    @Test func privacyURLsAreReadFromTheAppInfoBeingPrepared() async throws {
        let transport = FakeHTTPTransport([], routes: Canned.routes())
        let content = try await services(transport).privacyURLs(for: app)
        #expect(content.appInfoID == "info-next")
        #expect(content.primaryLocale.code == "en-US")
        #expect(content.locales.map(\.locale.code) == ["en-US", "fr-FR", "de-DE"])
        let english = try #require(StoreLocaleCatalog.locale(code: "en-US"))
        let french = try #require(StoreLocaleCatalog.locale(code: "fr-FR"))
        let german = try #require(StoreLocaleCatalog.locale(code: "de-DE"))
        #expect(content.remote(english)?.choicesURL == "https://lumen.example/privacy/choices")
        #expect(content.remote(german)?.policyURL == "")
        #expect(content.remote(french)?.localizationID == "loc-fr")
        let paths = transport.requests.compactMap(\.url?.path)
        #expect(paths.count == 3)
        #expect(Set(paths) == ["/v1/apps/0450000001/appInfos", "/v1/appInfos/info-next/appInfoLocalizations", "/v1/apps/0450000001/appStoreVersions"])
        // The requests the Store Page makes, so either can use the other's answers.
        #expect(transport.requests.allSatisfy { $0.url?.query() == "limit=200" })
        #expect(!content.hasTVOS)
    }

    @Test func anAppWithTVOSHasItsPolicysText() async throws {
        let content = try await services(Canned.withTVOS).privacyURLs(for: app)
        #expect(content.hasTVOS)
        #expect(content.remote(.englishUS)?.tvPolicyText == "Lumen keeps your journal on your device.")
        let table = PrivacyURLsTable(appID: app.id, content: content, changes: [])
        #expect(table.missingTVPolicyLocales == [.german])
        #expect(AppInformationSummary.PrivacyURLs(table: table).missingTVPolicyCount == 1)
    }

    /// The URLs still show when the versions can't be read.
    @Test func versionsThatDontLoadLeaveTheAppleTVTextOut() async throws {
        var changes = Canned.withTVOS
        changes[.versions] = Canned.notFound
        let content = try await services(changes).privacyURLs(for: app)
        #expect(!content.hasTVOS)
        #expect(content.locales.count == 2)
    }

    @Test func aServerErrorIsThrown() async {
        let failure = CannedHTTPResponse(statusCode: 500, body: #"{"errors":[{"status":"500","code":"UNEXPECTED_ERROR","title":"x","detail":"Boom"}]}"#)
        await #expect(throws: AppStoreConnectError.self) {
            try await services([.accessibilityDeclarations: failure]).accessibility(for: app)
        }
    }
}
