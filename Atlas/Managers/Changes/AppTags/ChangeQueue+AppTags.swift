//
//  ChangeQueue+AppTags.swift
//  Atlas
//

import Foundation

extension ChangeQueue {
    /// App Store Connect's tags were just read: the changes waiting are held
    /// to them (`AppTagQueueRule`).
    func noteAppTags(_ tags: [AppTag], for appID: StoreApp.ID) {
        guard changes.contains(where: { $0.appID == appID && $0.appTag != nil }) else { return }
        updateDrafts { _, changes in
            AppTagQueueRule.noting(shown: tags.filter(\.isShown).map(\.id), known: tags.map(\.id), for: appID, in: &changes)
        }
    }
}
