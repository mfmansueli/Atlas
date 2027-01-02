//
//  SampleAppInformationServices.swift
//  Atlas
//

import Foundation

/// `AppInformationServices` for the Sample App and DEBUG scenes: the sample apps' canned data
/// (`SampleAppInformationContent`), optionally failing with `error` or
/// slowed by `delay`, the same for accessibility and Apple's tags on their
/// own, and the countries App Compliance checks (`complianceError` fails
/// them). Never
/// contacts App Store Connect; notes, App Privacy worksheets and the demo
/// password stay in memory.
///
/// `opening` puts the section in a scene's state once it has loaded: a
/// page, an open sheet or popover. It runs once per scene.
@MainActor
struct SampleAppInformationServices: AppInformationServices {
    var error: AppStoreConnectError?
    var delay: Duration?
    var accessibilitySample = SampleAppInformationContent.AccessibilitySample.lumen
    var accessibilityError: AppStoreConnectError?
    var accessibilityDelay: Duration?
    /// Lumen's tags; the other sample apps have none.
    var lumenTags = SampleAppInformationContent.tags
    var tagsError: AppStoreConnectError?
    /// How long the tags take once the scene has opened: `tg-loading` reads
    /// them again on their page.
    var tagsDelay: Duration?
    var privacyURLsError: AppStoreConnectError?
    /// How long the privacy URLs take, for the loading scenes.
    var privacyURLsDelay: Duration?
    /// Lumen Journal has a tvOS version: the Apple TV Privacy Policy, only
    /// English's and German's written.
    var hasTVOS = false
    /// The app's countries can't be read, for App Compliance.
    var complianceError: AppStoreConnectError?
    /// Lumen's countries for App Compliance, in place of the usual sample.
    var lumenCompliance: ComplianceContent?
    /// The files App Store Connect has for Lumen's reviewer.
    var lumenReviewerFiles: [ReviewerFile] = []
    /// Lumen's own license agreement; Apple's standard one without it.
    var lumenLicense: CustomLicenseAgreement?
    var licenseError: AppStoreConnectError?
    var licenseDelay: Duration?
    /// Lumen's 1.4 still says © 2025 and has no contact phone, which 1.3's
    /// App Review details had: what the built-in suggestions find.
    var hasOutdatedDetails = false
    /// Lumen's content in place of the sample, e.g. a first version in
    /// Prepare for Submission (`info-export-first`).
    var lumenContent: AppInformationContent?
    /// Where the scene's versions are, shared with its Store Page and
    /// release card (`WorkspaceServices.followingOneVersion()`); 1.4 being
    /// prepared without one.
    var releaseState: SampleReleaseState?
    /// What was pushed in the Sample App, laid over the content.
    var ledger: SampleLedger?
    /// The newest uploads Export Compliance reads, newest first.
    var sampleBuilds: [EncryptionKeyBuild] = []
    let notes: any AppInformationNotesStore
    let privacy: any PrivacyWorksheetStore
    let secrets: any SecretStore
    var opening: Opening?

    init(
        error: AppStoreConnectError? = nil,
        delay: Duration? = nil,
        accessibilitySample: SampleAppInformationContent.AccessibilitySample = .lumen,
        accessibilityError: AppStoreConnectError? = nil,
        accessibilityDelay: Duration? = nil,
        privacy worksheet: PrivacyWorksheet = SamplePrivacyWorksheets.overview
    ) {
        self.error = error
        self.delay = delay
        self.accessibilitySample = accessibilitySample
        self.accessibilityError = accessibilityError
        self.accessibilityDelay = accessibilityDelay
        notes = InMemoryAppInformationNotesStore([SampleApps.AppID.lumen: SampleAppInformationContent.notes])
        privacy = InMemoryPrivacyWorksheetStore([SampleApps.AppID.lumen: worksheet])
        secrets = InMemorySecretStore()
    }

    /// The sample summary, with App Privacy from this scene's worksheet and
    /// the privacy URLs' coverage.
    func summary(for app: StoreApp) async throws -> AppInformationSummary {
        if let error { throw error }
        var summary = SampleSummaries.appInformation(for: app.id)
        summary.privacy = AppInformationSummary.Privacy(worksheet: privacy.worksheet(for: app.id))
        if app.id == SampleApps.AppID.lumen, let lumenContent { summary.unansweredAgeRating = lumenContent.ageRating.unanswered }
        if app.id == SampleApps.AppID.lumen, let lumenCompliance { summary.offSale = OffSaleNotice.notices(in: lumenCompliance) }
        if let urls = try? await privacyURLs(for: app) {
            summary.privacyURLs = AppInformationSummary.PrivacyURLs(table: PrivacyURLsTable(appID: app.id, content: urls, changes: []))
        }
        return summary
    }

    func privacyURLs(for app: StoreApp) async throws -> PrivacyURLsContent {
        if let privacyURLsDelay { try await Task.sleep(for: privacyURLsDelay) }
        if let privacyURLsError { throw privacyURLsError }
        let urls = SampleAppInformationContent.privacyURLs(for: app)
        let content = hasTVOS ? SampleAppInformationContent.withTVPolicies(urls) : urls
        return ledger?.applying(to: content, builder: Self.builder(app)) ?? content
    }

    func content(for app: StoreApp, versionID: String?) async throws -> AppInformationContent {
        if let delay { try await Task.sleep(for: delay) }
        if let error { throw error }
        guard app.id == SampleApps.AppID.lumen else {
            return SampleAppInformationContent.released(app, versionString: SampleSummaries.storePage(for: app.id).versionString ?? "1.0")
        }
        let sample = SampleAppInformationContent.lumen(versionID: versionID, phase: releaseState?.phase ?? .prepare)
        if var lumenContent {
            guard releaseState != nil else { return lumenContent }
            lumenContent.versions = sample.versions
            lumenContent.version = sample.version
            lumenContent.appInfoState = sample.appInfoState
            lumenContent.ids.versionID = sample.ids.versionID
            lumenContent.ids.appInfoID = sample.ids.appInfoID
            return pushed(lumenContent)
        }
        var content = sample
        if hasOutdatedDetails, content.isVersionEditable {
            content.general.copyright = "© 2025 Northpier Studio"
            content.general.release = .manual
            content.review.phone = ""
        }
        return content
    }

    /// `content` with what was pushed in the Sample App. How 1.4 goes out
    /// can also change while submitting: it's what the release card says.
    private func pushed(_ content: AppInformationContent) -> AppInformationContent {
        guard let ledger else { return content }
        var content = ledger.applying(to: content, appID: SampleApps.AppID.lumen)
        guard let timing = releaseState?.timing, content.version?.id == SampleReleaseData.versionID else { return content }
        content.general.release = ReleaseOption(rawValue: timing.releaseType)
        content.general.earliestReleaseDate = timing.date
        return content
    }

    /// Lumen has no trader status and no ICP Filing Number; the other
    /// sample apps have nothing missing.
    func compliance(for app: StoreApp) async throws -> ComplianceContent {
        if let complianceError { throw complianceError }
        guard app.id == SampleApps.AppID.lumen else { return SampleAppInformationContent.settledCompliance }
        return lumenCompliance ?? SampleAppInformationContent.compliance
    }

    func appTags(for app: StoreApp, appInfoID _: String?) async throws -> AppTagsContent {
        if let tagsDelay, opening?.hasRun == true { try await Task.sleep(for: tagsDelay) }
        if let tagsError { throw tagsError }
        guard app.id == SampleApps.AppID.lumen else { return AppTagsContent(tags: [], storeName: app.name, subtitle: nil) }
        return SampleAppInformationContent.tagsContent(ledger?.applying(to: lumenTags) ?? lumenTags)
    }

    /// The sample's own today: the boards' day keeps its year in 2027 too.
    var today: Date { SampleStage.today ?? SampleStage.boardDay }

    func previousReview(for app: StoreApp, content: AppInformationContent) async -> AppInformationBuiltInSuggestions.PreviousReview? {
        guard app.id == SampleApps.AppID.lumen, content.isVersionEditable else { return nil }
        return AppInformationBuiltInSuggestions.PreviousReview(versionString: SampleFacts.liveVersion, review: SampleAppInformationContent.review)
    }

    func reviewerFiles(detailID: String) async throws -> [ReviewerFile] {
        detailID == SampleAppInformationContent.reviewDetailID ? lumenReviewerFiles : []
    }

    func licenseAgreement(for app: StoreApp) async throws -> LicenseAgreementContent {
        if let licenseDelay { try await Task.sleep(for: licenseDelay) }
        if let licenseError { throw licenseError }
        guard app.id == SampleApps.AppID.lumen else { return .standard }
        let agreement = ledger.map { $0.applying(to: lumenLicense, builder: Self.builder(app)) } ?? lumenLicense
        return agreement.map { LicenseAgreementContent(id: SampleAppInformationContent.licenseID, custom: $0) } ?? .standard
    }

    func storeTerritories() async throws -> [AppTerritory] {
        AppTerritory.sorted(TerritoryCatalog.standard.territories.map { AppTerritory(id: $0.id, currencyCode: $0.currencyCode) })
    }

    func recentBuilds(for app: StoreApp) async -> [EncryptionKeyBuild] {
        app.id == SampleApps.AppID.lumen ? sampleBuilds : []
    }

    func accessibility(for app: StoreApp) async throws -> AccessibilityContent {
        if let accessibilityDelay { try await Task.sleep(for: accessibilityDelay) }
        if let accessibilityError { throw accessibilityError }
        guard app.id == SampleApps.AppID.lumen else { return SampleAppInformationContent.releasedAccessibility() }
        let content = SampleAppInformationContent.accessibility(accessibilitySample)
        return ledger?.applying(to: content, builder: Self.builder(app)) ?? content
    }

    private static func builder(_ app: StoreApp) -> AppInformationChangeBuilder {
        AppInformationChangeBuilder(appID: app.id, ids: SampleAppInformationContent.lumen(versionID: nil).ids)
    }

    /// Runs a scene's setup once, on the first view model that loads.
    @MainActor
    final class Opening {
        private var setUp: (@MainActor (AppInformationViewModel) async -> Void)?

        init(_ setUp: @escaping @MainActor (AppInformationViewModel) async -> Void) {
            self.setUp = setUp
        }

        var hasRun: Bool { setUp == nil }

        func run(on viewModel: AppInformationViewModel) async {
            guard let setUp else { return }
            self.setUp = nil
            await setUp(viewModel)
        }
    }
}
