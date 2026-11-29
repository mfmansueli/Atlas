//
//  ResultDecisionStore.swift
//  Atlas
//

import Foundation
import Observation

/// What the person decided on Results (board 98): the Worse changes they
/// kept, so Keep / Restore… doesn't ask again. Kept on this Mac.
@MainActor
@Observable
final class ResultDecisionStore {
    static let shared = ResultDecisionStore()

    private(set) var kept: Set<MeasuredChange.ID>
    @ObservationIgnored private let defaults: UserDefaults?

    static let key = "results.kept"

    init(defaults: UserDefaults? = .standard) {
        self.defaults = defaults
        kept = Set(defaults?.stringArray(forKey: Self.key) ?? [])
    }

    func keep(_ id: MeasuredChange.ID) {
        kept.insert(id)
        defaults?.set(kept.sorted(), forKey: Self.key)
    }

    /// Asks again: Restore put the old value back, so a new reading starts.
    func forget(_ id: MeasuredChange.ID) {
        kept.remove(id)
        defaults?.set(kept.sorted(), forKey: Self.key)
    }
}
