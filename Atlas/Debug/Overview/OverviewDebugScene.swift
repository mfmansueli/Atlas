//
//  OverviewDebugScene.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// One of board 105's states: the main window on Lumen Journal's Overview.
struct OverviewDebugScene: View {
    typealias Data = OverviewDebugData

    let id: String
    private let services: WorkspaceServices
    @State private var suggestions: FieldSuggestionStore
    @State private var analytics: AnalyticsStore
    @State private var release: ReleaseStore
    @State private var events: InAppEventsStore
    @State private var productPages: ProductPagesStore

    init(id: String) {
        self.id = id
        OverviewDebugStage.set(for: id)
        services = OverviewDebugStage.services(for: id)
        let isQuiet = id == "ov-quiet"
        _suggestions = State(initialValue: isQuiet ? FieldSuggestionStore() : Data.suggestions())
        _analytics = State(initialValue: Self.analytics(for: id))
        _events = State(initialValue: isQuiet ? InAppEventsStore() : SampleInAppEventsData.store())
        _productPages = State(initialValue: isQuiet ? ProductPagesStore() : SampleProductPagesData.store())
        let release = SampleReleaseData.store(OverviewDebugStage.phase(for: id))
        let today = OverviewDebugStage.today(for: id)
        release.now = { today }
        _release = State(initialValue: release)
    }

    var body: some View {
        DebugMainScene(
            services: services, selectedAppID: Data.appID, section: .overview,
            pendingChanges: id == "ov-quiet" || id == "ov-new" ? [] : [Data.priceCut],
            pushRecords: id == "ov-new" || id == "ov-quiet" ? [] : [Data.screenshotsPush],
            pricingModes: id == "ov-quiet" ? [Data.appID: .keepPrices] : DebugWorkspace.pricingModes,
            suggestions: suggestions, analytics: analytics, reviews: ReviewsStore(), events: events, productPages: productPages, release: release,
            isFree: id == "ov-free"
        )
        // Captured behind other windows, drawn as the front one.
        .environment(\.appearsActive, true)
        .task { openBar() }
    }

    private static func analytics(for id: String) -> AnalyticsStore {
        switch id {
        case "ov-new": Data.analytics(Data.firstDaysArchive, findsTrials: false)
        case "ov-quiet": Data.analytics(Data.archive, findsTrials: false)
        case "ov-crash": SampleAnalyticsData.store()
        default: Data.analytics(Data.archive)
        }
    }

    private func openBar() {
        guard id == "ov-bar" else { return }
        AutopilotBarCenter.shared.debugSet(appID: Data.appID)
        AssistantChatCenter.shared.debugSet(AssistantChat(), for: Data.appID, isOpen: true)
    }
}
#endif
