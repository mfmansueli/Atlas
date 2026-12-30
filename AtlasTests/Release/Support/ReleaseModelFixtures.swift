//
//  ReleaseModelFixtures.swift
//  AtlasTests
//

#if DEBUG
import Foundation
@testable import Atlas

/// The sample account's Lumen Journal 1.4 in one phase, over fakes that
/// record what Submit and the card send.
@MainActor
struct ReleaseModelFixtures {
    let release = FakeReleaseServices()
    let queue = ChangeQueue()
    let store = SampleReleaseData.store(.prepare)
    let events = InAppEventsStore()
    let claims = ProjectLinkClaimsCenter()
    let pages = ProductPagesStore()
    let pageSuggestions = ProductPageReviewSuggestionStore()
    let eventSuggestions = InAppEventSubmitSuggestionStore()
    let app = DebugFixtures.apps.first { $0.id == DebugFixtures.AppID.lumen } ?? DebugFixtures.apps[0]

    /// Lumen 1.4 in `phase`; What's New is missing in Italian unless
    /// `isWhatsNewComplete`.
    func model(
        _ phase: SampleReleasePhase = .prepare, isWhatsNewComplete: Bool = false, encryption: EncryptionAnswer? = nil,
        suggestions: FieldSuggestionStore = FieldSuggestionStore(), inAppEvents: [InAppEvent]? = nil
    ) async -> (model: ReleaseViewModel, services: WorkspaceServices) {
        var services = ReleaseDebugScenes.services(phase, encryption: encryption)
        services.inAppEvents = SampleInAppEventsServices(events: inAppEvents)
        if isWhatsNewComplete {
            var storePage = SampleStorePageServices()
            storePage.whatsNew = SampleReleaseData.whatsNew
                .merging([SampleReleaseData.missingLocale: SampleReleaseData.suggestedWhatsNew]) { _, new in new }
            services.storePage = storePage
        }
        release.status = SampleReleaseData.status(phase)
        services.release = release
        let push = PushController(queue: queue, history: PushHistory(), transport: FakePushTransport())
        let model = ReleaseViewModel(app: app, services: services, store: store, queue: queue, suggestions: suggestions, push: push)
        model.now = { SampleReleaseData.today }
        model.eventsStore = events
        model.linkClaims = claims
        model.pageStore = pages
        model.pageSuggestions = pageSuggestions
        model.eventSuggestions = eventSuggestions
        await model.load()
        await model.readReview(force: true)
        return (model, services)
    }
}
#endif
