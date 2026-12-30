//
//  ReleaseDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The DEBUG scenes of Submit for Review and release
/// (`-AtlasDebugScene <id>`), one per state on the design's board
/// 39, all on Overview with Lumen Journal 1.4. "Today" is Nov 16, 2026.
///
/// - `rel-prep`: before submitting: what goes to App Review and what's
///   missing (What's New in Italian, suggested).
/// - `rel-sheet`: the Submit sheet; `rel-sheet-push`: with four changes
///   not pushed yet, released right after approval; `rel-sheet-ok`: the
///   Italian What's New accepted and encryption answered, ready to submit.
/// - `rel-wait`, `rel-review`, `rel-pending` (approved, waiting for you),
///   `rel-phased` (day 3 of 7), `rel-paused`, `rel-rejected`, `rel-live`.
/// - `rel-sheet-blocked`: the Submit sheet with Lumen's App Information as
///   its sample has it: Age Rating questions unanswered and App Compliance
///   missing the trader status.
/// - `rel-refused`: App Store Connect refuses every write.
/// - `rel-proposed-*`: an assistant's proposal waiting on the card
///   (`ReleaseProposalDebugScenes`).
enum ReleaseDebugScenes {
    typealias AppIDs = DebugFixtures.AppID
    typealias Data = SampleReleaseData

    static let ids = [
        "rel-prep", "rel-sheet", "rel-sheet-push", "rel-sheet-ok", "rel-sheet-blocked", "rel-wait", "rel-review", "rel-pending", "rel-phased", "rel-paused",
        "rel-rejected", "rel-live", "rel-refused",
    ]

    /// The scenes that are the version card in one phase.
    private static let phases: [String: SampleReleasePhase] = [
        "rel-prep": .prepare, "rel-wait": .waiting, "rel-review": .review, "rel-pending": .pending, "rel-phased": .phased,
        "rel-paused": .paused, "rel-rejected": .rejected, "rel-live": .live, "rel-refused": .waiting,
    ]

    @MainActor
    static func view(for id: String) -> AnyView? {
        if let phase = phases[id] { return scene(phase, refusesWrites: id == "rel-refused") }
        switch id {
        case "rel-sheet":
            return scene(.prepare, launch: ReleaseDebugLaunch(opens: .version))
        case "rel-sheet-push":
            return scene(.prepare, launch: ReleaseDebugLaunch(opens: .version, timing: .afterApproval), pendingChanges: acceptedChanges)
        case "rel-sheet-ok":
            let launch = ReleaseDebugLaunch(opens: .version, encryption: .exempt)
            return scene(.prepare, launch: launch, pendingChanges: [acceptedWhatsNew], isWhatsNewAccepted: true)
        case "rel-sheet-blocked":
            let launch = ReleaseDebugLaunch(opens: .version, encryption: .exempt)
            return scene(.prepare, launch: launch, pendingChanges: [acceptedWhatsNew], isWhatsNewAccepted: true, isAppInformationComplete: false)
        default:
            return ReleaseProposalDebugScenes.view(for: id)
        }
    }

    /// The Italian What's New, accepted from Claude Code and not pushed.
    static var acceptedWhatsNew: PendingChange {
        let content = SampleStorePageContent.lumen(versionID: nil)
        let builder = ListingChangeBuilder(appID: AppIDs.lumen, ids: content.ids, versionString: Data.versionString)
        return PendingChange(
            id: builder.changeID(for: ListingFieldKey(Data.missingLocale, .whatsNew)), appID: AppIDs.lumen, section: .storePage,
            group: "Store Page · Version \(Data.versionString)", title: "\(Data.missingLocale.name) · What’s New", flagRegion: Data.missingLocale.regionCode,
            oldValue: "", newValue: Data.suggestedWhatsNew, source: .assistant(client: SampleReviewsData.client), requests: []
        )
    }

    /// Four changes accepted in Store Page, not pushed yet.
    static var acceptedChanges: [PendingChange] {
        [
            change("en-US.keywords", "English (U.S.) · Keywords", region: "US", value: "journal,diary,mood,gratitude,reflection"),
            change("en-US.promotionalText", "English (U.S.) · Promotional Text", region: "US", value: "New: the Mood Calendar shows your month in color."),
            change("de-DE.promotionalText", "German · Promotional Text", region: "DE", value: "Neu: Der Stimmungskalender zeigt deinen Monat in Farbe."),
            change("de-DE.keywords", "German · Keywords", region: "DE", value: "tagebuch,stimmung,dankbarkeit,reflexion"),
        ]
    }

    private static func change(_ key: String, _ title: String, region: String, value: String) -> PendingChange {
        PendingChange(
            id: "storePage.\(AppIDs.lumen).debug.\(key)", appID: AppIDs.lumen, section: .storePage,
            group: "Store Page · Version \(Data.versionString)", title: title, flagRegion: region, oldValue: "", newValue: value, requests: []
        )
    }

    @MainActor
    private static func scene(
        _ phase: SampleReleasePhase,
        launch: ReleaseDebugLaunch = ReleaseDebugLaunch(),
        pendingChanges: [PendingChange] = [],
        isWhatsNewAccepted: Bool = false,
        refusesWrites: Bool = false,
        isAppInformationComplete: Bool = true
    ) -> AnyView {
        ReleaseDebugLaunch.pending = launch
        let services = services(phase, encryption: launch.encryption, refusesWrites: refusesWrites, isAppInformationComplete: isAppInformationComplete)
        return AnyView(DebugMainScene(
            services: services, selectedAppID: AppIDs.lumen, section: .overview,
            pendingChanges: pendingChanges,
            suggestions: isWhatsNewAccepted ? FieldSuggestionStore() : Data.suggestions(), release: Data.store(phase)
        ))
    }

    /// Lumen 1.4 in `phase`, with What's New written everywhere but in
    /// Italian, and the encryption question open unless `encryption`
    /// answers it (the sample's Export Compliance has an answer). Every
    /// Age Rating question is answered unless `isAppInformationComplete`
    /// is false, which keeps the App Information sample as it is.
    @MainActor
    static func services(
        _ phase: SampleReleasePhase, encryption: EncryptionAnswer? = nil, refusesWrites: Bool = false, isAppInformationComplete: Bool = true
    ) -> WorkspaceServices {
        var services = WorkspaceServices.debug
        if isAppInformationComplete, var information = services.appInformation as? SampleAppInformationServices {
            var content = SampleAppInformationContent.lumen(versionID: nil)
            for question in AgeRatingQuestion.allCases {
                content.ageRating.apiValues[question.apiKey] = question.defaultAnswer.apiValue
            }
            information.lumenContent = content
            services.appInformation = information
        }
        let notes = services.appInformation.notes
        var kept = notes.notes(for: AppIDs.lumen)
        kept.exportAnswers = encryption?.answers
        notes.setNotes(kept, for: AppIDs.lumen)
        services.release = SampleReleaseServices(state: SampleReleaseState(phase), refusesWrites: refusesWrites)
        var storePage = SampleStorePageServices()
        storePage.whatsNew = Data.whatsNew
        services.storePage = storePage
        return services
    }
}
#endif
