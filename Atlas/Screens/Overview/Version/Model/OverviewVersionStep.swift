//
//  OverviewVersionStep.swift
//  Atlas
//

import Foundation

/// One of a version's three steps: get it ready, Apple reviews it, on the
/// App Store.
struct OverviewVersionStep: Identifiable, Hashable, Sendable {
    enum State: Hashable, Sendable {
        case done
        case current
        case rejected
        case upcoming
    }

    /// Its place, 1 to 3.
    var id: Int
    var title: String
    var state: State

    /// How many steps are done, and what the next one is doing.
    enum Progress: Hashable, Sendable {
        case preparing
        /// Nothing left to get ready, not sent yet.
        case ready
        case inReview
        case rejected
        case approved
        case live
    }

    static func steps(_ progress: Progress) -> [OverviewVersionStep] {
        let states: [State] = switch progress {
        case .preparing: [.current, .upcoming, .upcoming]
        case .ready: [.done, .upcoming, .upcoming]
        case .inReview: [.done, .current, .upcoming]
        case .rejected: [.done, .rejected, .upcoming]
        case .approved: [.done, .done, .current]
        case .live: [.done, .done, .done]
        }
        let titles = [
            String(localized: "Get it ready", comment: "kind:label · the version card’s first step"),
            progress == .rejected
                ? String(localized: "Apple rejected it", comment: "kind:label · the version card’s second step, after a rejection")
                : String(localized: "Apple reviews it", comment: "kind:label · the version card’s second step"),
            String(localized: "On the App Store", comment: "kind:label · the version card’s third step"),
        ]
        return titles.indices.map { OverviewVersionStep(id: $0 + 1, title: titles[$0], state: states[$0]) }
    }

    /// "Step 2, Apple reviews it, now".
    var accessibilityText: String {
        let state = switch state {
        case .done: String(localized: "done", comment: "kind:accessibility-label · a step of the version card")
        case .current: String(localized: "now", comment: "kind:accessibility-label · a step of the version card")
        case .rejected: String(localized: "needs a fix", comment: "kind:accessibility-label · a step of the version card")
        case .upcoming: String(localized: "later", comment: "kind:accessibility-label · a step of the version card")
        }
        return String(localized: "Step \(id), \(title), \(state)", comment: "kind:accessibility-label · a step of the version card")
    }
}
