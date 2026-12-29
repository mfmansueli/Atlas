//
//  PushProgressStep+Item.swift
//  Atlas
//

import Foundation

/// The steps of a push row, from how far its change got.
extension PushProgressStep {
    static func steps(of item: PushItem) -> [PushProgressStep] {
        item.outline.map { outline in
            let state = state(of: outline.range, in: item)
            var parts = outline.range.lazy.compactMap { item.parts[$0] }.first { $0.count > 1 }
            // Nothing goes any more: what never went wasn't sent.
            if state.isFinished { parts = parts?.stopped }
            return PushProgressStep(
                id: outline.range.lowerBound, title: outline.title, state: state, parts: parts,
                fraction: fraction(of: outline.range, parts: parts, state: state, in: item)
            )
        }
    }

    /// Whether the row has anything to open: more than one step, or one
    /// that goes to several countries or languages.
    static func canOpen(_ item: PushItem) -> Bool {
        item.outline.count > 1 || item.parts.values.contains { $0.count > 1 }
    }

    /// How much of the change went, 0 to 1: each step counts the same, the
    /// one on its way by its countries or requests.
    static func fraction(of item: PushItem) -> Double {
        let steps = steps(of: item)
        guard !steps.isEmpty else { return 0 }
        return steps.reduce(0) { $0 + $1.fraction } / Double(steps.count)
    }

    private static func state(of range: Range<Int>, in item: PushItem) -> PushProgressState {
        if item.status == .done || range.allSatisfy(item.hasSent) { return .done }
        let isCurrent = range.contains(item.sentRequestCount)
        return switch item.status {
        case .queued: .waiting
        case .sending: isCurrent ? .sending : .waiting
        case let .failed(reason): isCurrent ? .failed(reason) : .notSent
        case .done, .conflict, .notSent: .notSent
        }
    }

    private static func fraction(of range: Range<Int>, parts: PushStepParts?, state: PushProgressState, in item: PushItem) -> Double {
        if state == .done { return 1 }
        if let parts { return parts.fraction }
        return Double(range.count(where: item.hasSent)) / Double(range.count)
    }
}
