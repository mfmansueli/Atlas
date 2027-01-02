//
//  MCPReleaseReadiness.swift
//  Atlas
//

import Foundation

/// What the Submit sheet checks before a version goes to App Review, read
/// for the release tools: What's New in every language (written, accepted
/// and not pushed, suggested or missing), the encryption answer kept in
/// Export Compliance, the changes waiting in Review & Push, App Compliance
/// and the age rating as App Information works them out, and whether the
/// primary language has screenshots. What
/// else could go is `MCPReviewState`.
@MainActor
struct MCPReleaseReadiness {
    var whatsNew: [WhatsNewRow] = []
    var savedEncryption: EncryptionAnswer?
    var pendingChanges = 0
    /// Nil when App Information couldn't be read.
    var unansweredAgeRating: [AgeRatingQuestion]?
    /// Nil when App Compliance couldn't be worked out.
    var compliance: SubmissionFacts.ComplianceCounts?
    /// Nil when they couldn't be read.
    var screenshots: SubmissionFacts.Screenshots?

    static func load(for status: ReleaseStatus, app: StoreApp, in context: MCPToolContext) async -> MCPReleaseReadiness {
        let workspace = context.workspace
        let services = workspace.services
        var readiness = MCPReleaseReadiness()
        let content = try? await services.storePage.content(for: app, versionID: status.version.id)
        readiness.whatsNew = WhatsNewRow.rows(
            for: content, appID: app.id, queue: workspace.changes, suggestions: workspace.suggestions ?? FieldSuggestionStore()
        )
        readiness.savedEncryption = EncryptionAnswer(services.appInformation.notes.notes(for: app.id).exportAnswers)
        readiness.pendingChanges = workspace.changes.count(for: app.id)
        await readiness.readAppInformation(app, workspace: workspace)
        if let content { await readiness.readScreenshots(content, of: status.version, app: app, workspace: workspace) }
        return readiness
    }

    /// The primary language's sets on the version, the only ones read: on
    /// any device of an iPhone or iPad app, and on the app's own otherwise.
    private mutating func readScreenshots(_ content: StorePageContent, of version: ReleaseVersion, app: StoreApp, workspace: MCPWorkspace) async {
        let primary = content.primaryLocale
        guard content.version.id == version.id, let localizationID = content.ids.versionLocalizations[primary],
              let live = try? await workspace.services.screenshots.liveScreenshots(for: app, localizations: [primary: localizationID])
        else { return }
        let display: ScreenshotDisplayType
        switch content.version.platformOrIOS {
        case StorePageVersion.iOSPlatform:
            // The device is only named when there's none.
            display = live.hasOwnSet(locale: primary.code)
                ? .iPhone : await MCPScreenshotDevices.load(for: app, document: nil, in: workspace).mainDisplay
        case ScreenshotsContext.macPlatform: display = .mac
        case ScreenshotsContext.visionPlatform: display = .visionPro
        default: return
        }
        let hasAny = content.version.platformOrIOS == StorePageVersion.iOSPlatform
            ? live.hasOwnSet(locale: primary.code)
            : live.set(locale: primary.code, displayType: display) != nil
        screenshots = SubmissionFacts.Screenshots(primary: primary, displayType: display, hasAny: hasAny)
    }

    /// Age Rating's answers with the queued ones on top, and App
    /// Compliance's page, as the App Information section works them out.
    private mutating func readAppInformation(_ app: StoreApp, workspace: MCPWorkspace) async {
        if let content = try? await workspace.services.appInformation.content(for: app, versionID: nil) {
            let builder = AppInformationChangeBuilder(appID: app.id, ids: content.ids, versionString: content.version?.versionString)
            let values = AppInformationSlotValues(
                content: content, accessibility: nil, builder: builder, changes: workspace.changes.changes(for: app.id, section: .appInformation)
            )
            unansweredAgeRating = AgeRatingQuestion.allCases.filter { values.value(.ageRating($0)).isEmpty }
        }
        if let state = try? await MCPComplianceState.load(app, workspace: workspace) {
            compliance = SubmissionFacts.ComplianceCounts(state.report)
        }
    }

    /// The answer `build` carries, else the one kept in Export Compliance.
    func encryption(for build: ReleaseBuild?) -> EncryptionAnswer? {
        EncryptionAnswer.known(saved: savedEncryption, build: build)
    }

    /// Languages with no What's New and nothing suggested.
    var missingWhatsNew: [WhatsNewRow] {
        whatsNew.filter { $0.state == .missing }
    }

    /// Languages whose What's New waits as a suggestion for the person.
    var suggestedWhatsNew: [WhatsNewRow] {
        whatsNew.filter { if case .suggested = $0.state { true } else { false } }
    }

    /// The shared facts with the sheet's starting choices: the attached
    /// build, else the newest that's ready (`SubmissionFacts`).
    func facts(for status: ReleaseStatus) -> SubmissionFacts {
        let build = ReleaseViewModel.defaultBuildID(in: status).flatMap { id in status.builds.first { $0.id == id } }
        return SubmissionFacts(
            build: build,
            hasReadyBuild: build != nil,
            whatsNew: whatsNew,
            encryption: encryption(for: build),
            isReviewInformationComplete: status.isReviewInformationComplete,
            compliance: compliance,
            unansweredAgeRating: unansweredAgeRating,
            screenshots: screenshots
        )
    }

    /// What stops Submit with the sheet's starting choices, in the sheet's
    /// words: "upload a build from Xcode", "add What’s New in Italian",
    /// "answer 3 Age Rating questions"…
    func blockers(for status: ReleaseStatus) -> [String] {
        facts(for: status).blockers.filter(\.stopsSubmit).map(\.phrase)
    }

    /// What the person should still do that doesn't stop Submit: App
    /// Compliance, whose missing answers stop sales in some countries.
    func warnings(for status: ReleaseStatus) -> [String] {
        facts(for: status).blockers.filter { !$0.stopsSubmit }.map(\.phrase)
    }
}
