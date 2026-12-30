//
//  MenuBarPicturesDebugData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Make the Picture… in the menu bar (board 110), worded by the real
/// `BackgroundWork`: one purchase's being drawn, another's to choose from,
/// and one the assistant ended without.
@MainActor
enum MenuBarPicturesDebugData {
    private typealias Data = PromotedPurchasesSampleData

    /// Kept: a scene is made again on every render.
    static let snapshot: MenuBarSnapshot = {
        let changes = ChangeQueue()
        let studio = PromotedPictureStudio(runs: [
            Data.run(.making, pictures: 1), Data.run(.ready, pictures: 3, for: Data.monthly), Data.run(.failed, pictures: 0, for: Data.lifetime),
        ])
        let work = BackgroundWork(
            push: PushController(queue: changes, history: PushHistory()), changes: changes, suggestions: FieldSuggestionStore(),
            preferences: AppPreferences(defaults: nil), autopilot: AutopilotCenter(), reviews: ReviewsStore(), releases: ReleaseStore(),
            releaseProposals: ReleaseProposalStore(), analytics: AnalyticsStore(), artwork: EventArtworkStudio(), pageShots: PageShotsStudio(),
            pictures: studio, defaults: nil
        )
        work.library = DebugFixtures.apps
        return MenuBarSnapshot(jobs: work.jobs(at: .now), needs: work.needs, checkLine: MenuBarDebugScenes.checkLine)
    }()
}
#endif
