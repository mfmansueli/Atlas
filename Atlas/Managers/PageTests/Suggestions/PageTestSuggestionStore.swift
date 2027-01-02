//
//  PageTestSuggestionStore.swift
//  Atlas
//

import Foundation
import Observation

/// The page test suggestions waiting, one per app: a new one takes the
/// place of the last. They last while Atlas is open, like an assistant's
/// other suggestions about App Review.
@MainActor
@Observable
final class PageTestSuggestionStore {
    static let shared = PageTestSuggestionStore()

    private var byApp: [StoreApp.ID: PageTestSuggestion] = [:]

    func suggestion(for appID: StoreApp.ID) -> PageTestSuggestion? { byApp[appID] }

    func put(_ suggestion: PageTestSuggestion, for appID: StoreApp.ID) {
        byApp[appID] = suggestion
    }

    /// Done, dismissed or withdrawn.
    func remove(for appID: StoreApp.ID) {
        byApp[appID] = nil
    }

    /// The app whose suggestion has this ID.
    func appID(of suggestionID: String) -> StoreApp.ID? {
        byApp.first { $0.value.id == suggestionID }?.key
    }
}
