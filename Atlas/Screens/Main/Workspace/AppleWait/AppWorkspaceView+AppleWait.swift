//
//  AppWorkspaceView+AppleWait.swift
//  Atlas
//

import Foundation

extension AppWorkspaceView {
    /// The open section's wait for Apple, in words; nil while nothing
    /// waits. Never in the Sample App, which asks Apple nothing.
    var waitText: AppleWaitText? {
        let section = navigator.section
        guard let wait = services.waits?.visible[section] else { return nil }
        return AppleWaitText(wait: wait, section: section, readAt: readAt(section))
    }

    /// The same wait for the line under the section's title.
    func statusWait(isPageLoading: Bool) -> WorkspaceSectionStatus.Wait? {
        waitText.map { text in
            WorkspaceSectionStatus.Wait(text: text.status(isPageLoading: isPageLoading), spoken: text.spokenStatus(isPageLoading: isPageLoading))
        }
    }

    /// When what `section` shows was read.
    private func readAt(_ section: AppWorkspaceSection) -> Date? {
        switch section {
        case .reviews: reviewsStore?.archive(for: app.id).fetchedAt
        case .analytics: analytics?.record(for: app.id).lastChecked
        default: sectionModels?.keptModels(for: app.id)?.lastRead(of: section)
        }
    }
}
