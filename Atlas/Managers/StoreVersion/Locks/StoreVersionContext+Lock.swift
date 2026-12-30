//
//  StoreVersionContext+Lock.swift
//  Atlas
//

import Foundation

extension StoreVersionContext {
    /// Why Suggest Texts, Translate and the actions that change screenshots
    /// are off: Apple has the next version. Nil when they're on.
    var lockReason: String? {
        suggestionsWait ? next.apple?.listingVersion.lockReason : nil
    }
}
