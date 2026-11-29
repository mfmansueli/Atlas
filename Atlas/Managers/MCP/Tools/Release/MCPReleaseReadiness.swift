//
//  MCPReleaseReadiness.swift
//  Atlas
//

import Foundation

/// What the Submit sheet checks before a version goes to App Review, read
/// for the release tools: What's New in every language (written, accepted
/// and not pushed, suggested or missing), the In-App Events that could go
/// with it, the encryption answer kept in Export Compliance, the changes
/// waiting in Review & Push, and App Compliance and the age rating as App
/// Information works them out.
@MainActor
struct MCPReleaseReadiness {
    var whatsNew: [WhatsNewRow] = []
    /// Drafts (and events ready for review or rejected) that haven't ended.
    var offeredEvents: [InAppEvent] = []
    /// Nil when the events couldn't be read.
    var eventsError: String?
    var savedEncryption: EncryptionAnswer?
    var pendingChanges = 0
    /// Nil when App Information couldn't be read.
    var unansweredAgeRating: [AgeRatingQuestion]?
    /// Nil when App Compliance couldn't be worked out.
    var compliance: SubmissionFacts.ComplianceCounts?

    static func load(for status: ReleaseStatus, app: StoreApp, in context: MCPToolContext, now: Date) async -> MCPReleaseReadiness {
        let workspace = context.workspace
        let services = workspace.services
        var readiness = MCPReleaseReadiness()
        let content = try? await services.storePage.content(for: app, versionID: status.version.id)
        readiness.whatsNew = WhatsNewRow.rows(
            for: content, appID: app.id, queue: workspace.changes, suggestions: workspace.suggestions ?? FieldSuggestionStore()
        )
        do {
            readiness.offeredEvents = try await ReleaseViewModel.offeredEvents(in: services.inAppEvents.events(for: app), now: now)
        } catch {
            readiness.eventsError = error.localizedDescription
        }
        readiness.savedEncryption = EncryptionAnswer(services.appInformation.notes.notes(for: app.id).exportAnswers)
        readiness.pendingChanges = workspace.changes.count(for: app.id)
        await readiness.readAppInformation(app, workspace: workspace)
        return readiness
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
            unansweredAgeRating: unansweredAgeRating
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
