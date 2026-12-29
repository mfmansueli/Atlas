//
//  PushStepParts.swift
//  Atlas
//

import Foundation

/// The countries or languages one step of a change goes to, and where each
/// stands: what a push row shows when it's opened. Built from the step's
/// `PushStepPartsEvent`s, so every count is of things that happened.
struct PushStepParts: Hashable, Sendable {
    enum Kind: Hashable, Sendable {
        case countries
        case languages
    }

    var kind: Kind
    private(set) var parts: [PushStepPart] = []

    init(_ kind: Kind) {
        self.kind = kind
    }

    var count: Int { parts.count }
    var doneCount: Int { parts.count { $0.state == .done } }
    var refusedCount: Int { parts.count { $0.state.failureReason != nil } }
    /// The share that went, 0 to 1.
    var fraction: Double { parts.isEmpty ? 0 : Double(doneCount) / Double(count) }

    mutating func apply(_ event: PushStepPartsEvent) {
        switch event {
        case let .listed(ids, done):
            var seen: Set<String> = []
            parts = ids.filter { seen.insert($0).inserted }.map { PushStepPart(id: $0, state: done.contains($0) ? .done : .waiting) }
        case let .changed(ids, state):
            let changed = Set(ids)
            for index in parts.indices where changed.contains(parts[index].id) {
                parts[index].state = state
            }
        }
    }

    /// The same once nothing goes any more: what never went wasn't sent.
    var stopped: PushStepParts {
        var stopped = self
        for index in stopped.parts.indices where !stopped.parts[index].state.isFinished {
            stopped.parts[index].state = .notSent
        }
        return stopped
    }

    /// "Brazil", "Portuguese (Brazil)"; the ID when Atlas doesn't know it.
    func name(of id: String) -> String {
        switch kind {
        case .countries: TerritoryCatalog.standard.territory(alpha3: id)?.name ?? id
        case .languages: StoreLocaleCatalog.locale(code: id)?.name ?? id
        }
    }
}
