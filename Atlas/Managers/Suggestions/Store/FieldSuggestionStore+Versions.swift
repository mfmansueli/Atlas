//
//  FieldSuggestionStore+Versions.swift
//  Atlas
//

import Foundation

// Suggestions for a version Apple has wait: they leave the badges, the
// Overview and Accept All, and come back once it can change.
extension FieldSuggestionStore {
    /// Follows the versions every page shows. Set once, by the app.
    func follow(_ versions: StoreVersionStore) {
        waits = { [weak versions] in versions?.waits($0) ?? false }
    }
}
