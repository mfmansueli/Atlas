//
//  OverviewSectionView+Debug.swift
//  Atlas
//

#if DEBUG
import Foundation

@MainActor
extension OverviewSectionView {
    /// DEBUG scenes set it to click Suggest Everything… once Overview
    /// appears (design `ev-wait`, `ev-busy`).
    static var debugRequestsSuggestEverything = false

    func debugActions() async {
        if Self.debugRequestsSuggestEverything {
            Self.debugRequestsSuggestEverything = false
            navigator.requestsSuggestEverything = true
        }
        guard let launch = OverviewDebugLaunch.pending else { return }
        OverviewDebugLaunch.pending = nil
        for _ in 0..<50 where isLoading || shownContent == nil {
            try? await Task.sleep(for: .milliseconds(100))
        }
        if launch.refreshes { navigator.refresh() }
        showsEveryRow = launch.showsEveryRow
        if let row = launch.row {
            let shown = (versionContent?.groups.flatMap(\.rows) ?? []) + laterContent(resultEntries, page: shownContent, shownAbove: []).rows
            openRow = shown.first { $0.id.hasPrefix(row) }?.id
        }
        switch launch.opens {
        case .questions: performer.perform(OverviewRowAction.answerQuestions)
        case .link:
            let links = versionContent?.groups.flatMap(\.rows).compactMap { row -> OverviewRowAction? in
                if case .editLink = row.detail?.action { return row.detail?.action }
                return nil
            }
            if let link = links?.first { performer.perform(link) }
        case .message: sheets.pastesMessage = true
        case .submit: navigator.isSubmitPresented = true
        case .growPlan:
            // Without the helper the request would go to the clipboard.
            for _ in 0..<100 where !launcher.canStart {
                try? await Task.sleep(for: .milliseconds(100))
            }
            if launcher.canStart { planCoordinator.start() }
        case nil: break
        }
    }
}
#endif
