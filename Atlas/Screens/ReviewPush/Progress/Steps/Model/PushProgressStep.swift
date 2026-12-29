//
//  PushProgressStep.swift
//  Atlas
//

import Foundation

/// One step of a change on its way, as its open row lists it: "Prices",
/// done, with the countries it went to.
struct PushProgressStep: Identifiable, Hashable, Sendable {
    /// The step's first request in the change.
    var id: Int
    var title: String
    var state: PushProgressState
    /// Its countries or languages, when it goes to more than one.
    var parts: PushStepParts?
    /// The share that went, 0 to 1.
    var fraction: Double

    /// "173 of 175", "173 of 175 · 2 failed"; nil without countries or
    /// languages.
    var countText: String? {
        guard let parts else { return nil }
        let went = String(localized: "\(parts.doneCount) of \(parts.count)", comment: "kind:progress-step")
        guard parts.refusedCount > 0 else { return went }
        return went + " · " + String(localized: "\(parts.refusedCount) failed", comment: "kind:pill · a push in Activity, amber")
    }
}
