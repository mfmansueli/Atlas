//
//  StoreVersionStore+Screenshots.swift
//  Atlas
//

import Foundation

extension StoreVersionStore {
    /// Suggested captions wait: the version takes no screenshots now, since
    /// Apple has it, or it's in a draft submission. They're out of the
    /// badges, the Overview and Accept All until it does again.
    func captionsWait(for appID: StoreApp.ID) -> Bool {
        context(for: appID).map { !$0.canEditScreenshots } ?? false
    }
}
