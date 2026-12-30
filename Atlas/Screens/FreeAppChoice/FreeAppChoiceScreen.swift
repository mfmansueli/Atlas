//
//  FreeAppChoiceScreen.swift
//  Atlas
//

import SwiftUI

/// The main window's “Which app is yours to manage on Free?” (board 102):
/// the library's apps with what waits in each, counted as the app menu
/// counts them. Manage <app> makes it Free's app and opens it; Try Pro
/// Free for a Week opens the paywall, which opens the app once Pro is
/// bought.
struct FreeAppChoiceScreen: View {
    let pro: ProGate
    let library: AppListViewModel
    /// Nil hides Back.
    var onBack: (() -> Void)?
    /// After the app is picked (Manage, or Pro bought).
    let onChosen: () -> Void

    @Environment(AppSummaryStore.self) private var summaries
    @Environment(ChangeQueue.self) private var changes
    @Environment(PricingModeStore.self) private var pricingModes
    @Environment(FieldSuggestionStore.self) private var suggestions
    /// Every app's versions; nil in previews without the app's.
    @Environment(StoreVersionStore.self) private var versions: StoreVersionStore?

    var body: some View {
        FreeAppChoiceView(choice: choice, onManage: manage, onTryPro: tryPro, onBack: onBack)
    }

    private var choice: FreeAppChoice {
        FreeAppChoice(
            options: library.apps.map { FreeAppOption(app: $0, waitingCount: waitingCount($0)) },
            currentID: pro.freeAppID
        )
    }

    /// Suggestions and answers waiting, as the app menu shows them; nil
    /// until the app's summary has been read.
    private func waitingCount(_ app: StoreApp) -> Int? {
        guard summaries.isSettled(app.id) else { return nil }
        return SectionBadgeCounts(
            appID: app.id,
            suggestions: suggestions,
            screenshots: ScreenshotsDocumentCenter.shared,
            captionsWait: versions?.captionsWait(for: app.id) ?? false,
            pricing: SectionBadgeCounts.pricingCount(appID: app.id, summaries: summaries, modes: pricingModes, changes: changes, retention: .shared),
            extras: SectionBadgeCounts.Extras(releaseProposals: ReleaseProposalStore.shared.pending(for: app.id).count)
        ).total
    }

    private func manage(_ option: FreeAppOption) {
        pro.chooseFreeApp(option.id, name: option.name)
        library.selectedAppID = option.id
        onChosen()
    }

    /// With Pro every app opens: the one picked first.
    private func tryPro(_ option: FreeAppOption) {
        pro.require(.secondApp) {
            pro.isChoosingFreeApp = false
            library.selectedAppID = option.id
            onChosen()
        }
    }
}
