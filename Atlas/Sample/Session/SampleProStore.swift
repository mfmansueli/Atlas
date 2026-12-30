//
//  SampleProStore.swift
//  Atlas
//

import Foundation

/// The sample's own gate sells nothing: everything of Pro is open in it.
/// A purchase from the sample goes through the app's real gate.
struct SampleProStore: ProStore {
    func status() async -> ProStatus { .free }
    func statusUpdates() -> AsyncStream<ProStatus> { AsyncStream { $0.finish() } }
    func offers() async throws -> [ProOffer] { [] }
    func purchase(_: ProPlan) async -> ProPurchaseOutcome { .cancelled }
    func restore() async -> ProStatus { .free }
}
