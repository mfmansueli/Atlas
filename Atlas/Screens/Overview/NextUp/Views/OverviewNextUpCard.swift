//
//  OverviewNextUpCard.swift
//  Atlas
//

import SwiftUI

/// Next up for the app the Overview shows (board 97), read from the
/// stores the window already keeps: the version's blockers, App Review
/// risks, Review & Push, suggestions, findings and review replies
/// (`NextUpGatherer`). Works on Free for the chosen free app.
struct OverviewNextUpCard: View {
    /// The tour's “Start here” anchor (board 102) and the UI tests'.
    static let anchorIdentifier = "overview.nextUp"

    let app: StoreApp
    let services: any StorePageServices
    let release: ReleaseViewModel?
    let content: StorePageContent?
    let counts: SectionBadgeCounts
    let appCount: Int
    let isLoading: Bool
    let failed: Bool

    @Environment(ChangeQueue.self) private var changes
    @Environment(FieldSuggestionStore.self) private var suggestions
    @Environment(WorkspaceNavigator.self) private var navigator
    @Environment(MCPServerController.self) private var assistants
    @Environment(AppSummaryStore.self) private var summaries
    @Environment(AnalyticsStore.self) private var analytics: AnalyticsStore?
    @Environment(ReviewsStore.self) private var reviews: ReviewsStore?
    @Environment(ProGate.self) private var pro: ProGate?
    @Environment(PushController.self) private var push: PushController?
    @Environment(WorkspaceSectionModels.self) private var sectionModels: WorkspaceSectionModels?
    /// When the shown list was last read without an error.
    @State private var listedAt = Date.now

    var body: some View {
        NextUpCardContent(
            state: state, footer: footer, emptyText: emptyText, perform: { performer.perform($0) }, tryAgain: { navigator.refresh() }
        )
        .onChange(of: snapshot) {
            if !failed { listedAt = .now }
        }
    }

    private var state: NextUpCardState {
        if isLoading, release?.status == nil { return .loading(appName: app.name) }
        return failed ? .failed(snapshot, listedAt: listedAt) : .ready(snapshot)
    }

    private var snapshot: NextUpSnapshot {
        let gatherer = NextUpGatherer(changes: changes, suggestions: suggestions, analytics: analytics, reviews: reviews, isFree: pro?.isFree == true)
        return gatherer.snapshot(
            for: app, primaryLocale: content?.primaryLocale.code, blocked: blocked, sectionCounts: NextUpGatherer.sectionCounts(counts)
        )
    }

    private var blocked: NextUpGatherer.Blocked? {
        guard let release, release.phase == .prepare else { return nil }
        let blockers = release.submissionBlockers
        return blockers.isEmpty ? nil : NextUpGatherer.Blocked(versionString: release.versionString, blockers: blockers)
    }

    private var footer: String {
        guard pro?.isFree == true, appCount > 1 else { return NextUpSnapshot.footer }
        return NextUpSnapshot.freeFooter(appName: app.name, appCount: appCount)
    }

    private var emptyText: String {
        guard let release, release.phase == .live else {
            return String(localized: "Every suggestion is decided. Results keep reading what you changed.", comment: "kind:empty-text · Next up")
        }
        return String(
            localized: "\(release.versionString) is live and every suggestion is decided. Results keep reading what you changed.",
            comment: "kind:empty-text · Next up"
        )
    }

    private var performer: NextUpPerformer {
        NextUpPerformer(
            app: app, navigator: navigator, changes: changes, suggestions: suggestions, workspace: assistants.workspace
        ) { [app, services, changes, suggestions, summaries, push, sectionModels] in
            await sectionModels?.models(for: app.id).loadedStorePage {
                StorePageViewModel(app: app, services: services, queue: changes, suggestions: suggestions, summaries: summaries, push: push)
            }
        }
    }
}
