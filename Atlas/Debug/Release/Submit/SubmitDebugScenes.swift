//
//  SubmitDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// DEBUG scenes of board 107 (README-DS §21), everything in one review:
/// - `su-ready`: 1.4 and four more things ready; `su-less`: one left out;
///   `su-push`: four changes that aren't in App Store Connect;
///   `su-problem`: a purchase without its screenshot; `su-nover`: 1.4
///   misses a text, the rest can go; `su-none`: nothing to submit;
///   `su-risks`: 1.4 ready, with 2 things Apple may reject it for.
/// - `su-wn`, `su-enc`: the questions before the list; `su-bld`,
///   `su-rel`: the build and how it's released; `su-bld-refused`: a newer
///   build Apple couldn't process, and one with a warning.
/// - `su-ov`, `su-review`, `su-sent`, `su-reject-ov`, `su-out`: the
///   Overview before, during and after; `su-full`: Apple has two reviews;
///   `su-in`: what's inside one; `su-reject`, `su-reject-version`:
///   something rejected; `su-take`: Take It Out's question.
/// - `su-draft`, `su-draft-list`: 1.4 is out and 1.5 is only in Atlas.
@MainActor
enum SubmitDebugScenes {
    typealias Data = SampleReleaseData
    typealias Links = InAppEventsDeepLinkDebugScenes

    static let ids = [
        "su-ready", "su-less", "su-push", "su-problem", "su-nover", "su-none", "su-wn", "su-enc", "su-bld", "su-bld-refused", "su-rel", "su-ov", "su-review",
        "su-sent", "su-reject-ov", "su-out", "su-full", "su-in", "su-reject", "su-reject-version", "su-take",
        "su-draft", "su-draft-list", "su-risks",
    ]

    /// Italian's What's New isn't there, and Claude Code suggested it.
    private static let missesText: Set<String> = ["su-nover", "su-wn"]

    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        ProjectLinkClaimsCenter.shared.pin(Links.claims(declaresScheme: true), for: DebugFixtures.AppID.lumen)
        let events = SampleInAppEventsData.store()
        events.setDeepLinkReport(Links.report(opens: true), for: DebugFixtures.AppID.lumen)
        if id == "su-risks" { SubmitDebugStage.setRisks() }
        let launch = SubmitDebugStage.launch(for: id)
        ReleaseDebugLaunch.pending = launch
        return AnyView(DebugMainScene(
            services: services(for: id, encryption: launch.encryption), selectedAppID: DebugFixtures.AppID.lumen, section: .overview,
            pendingChanges: pendingChanges(for: id),
            suggestions: missesText.contains(id) ? Data.suggestions() : FieldSuggestionStore(),
            events: events, release: Data.store(SubmitDebugStage.state(for: id).phase)
        ))
    }

    private static func pendingChanges(for id: String) -> [PendingChange] {
        switch id {
        case "su-push": ReleaseDebugScenes.acceptedChanges
        case "su-draft", "su-draft-list": DebugReviewData.newVersionChanges
        default: []
        }
    }

    private static func services(for id: String, encryption: EncryptionAnswer?) -> WorkspaceServices {
        let state = SubmitDebugStage.state(for: id)
        var services = ReleaseDebugScenes.services(state.phase, encryption: encryption)
        var release = SampleReleaseServices(state: state)
        if id == "su-bld-refused" { release.tries = BuildTries(builds: Data.builds, uploads: [Data.refusedUpload] + Data.warnedUploads) }
        services.release = release
        // App Compliance has every answer: the card says what the sheet does.
        if var information = services.appInformation as? SampleAppInformationServices {
            information.lumenCompliance = SampleAppInformationContent.settledCompliance
            services.appInformation = information
        }
        let notes = services.appInformation.notes
        var kept = notes.notes(for: DebugFixtures.AppID.lumen)
        kept.compliance.regulatedMedicalDevice = false
        notes.setNotes(kept, for: DebugFixtures.AppID.lumen)
        services.inAppEvents = SampleInAppEventsServices(events: id == "su-none" ? [] : [SampleInAppEventsData.mood])
        if !missesText.contains(id) {
            var storePage = SampleStorePageServices(releaseState: state)
            storePage.whatsNew = Data.whatsNew.merging([Data.missingLocale: Data.suggestedWhatsNew]) { _, new in new }
            services.storePage = storePage
        }
        return services
    }
}
#endif
