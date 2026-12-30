//
//  AppInformationViewModel+Version.swift
//  Atlas
//

import Foundation

// What the version's stage means for General: the bar over it while Apple
// has the version, and the suggestions that wait until it can change.
extension AppInformationViewModel {
    /// The versions of a page that went to Apple with the version, for its
    /// bar; nil on the pages that can change at any time.
    func sentContext(on page: AppInformationPage) -> StoreVersionContext? {
        guard page == .general, let versionContext, versionContext.stage.isWithApple else { return nil }
        return versionContext
    }

    /// "10 suggestions wait until then."
    func waitingSuggestionCount(on page: AppInformationPage) -> Int {
        suggestions.waiting(for: app.id, area: .appInformation).count { $0.target.scope.page == page }
    }
}
