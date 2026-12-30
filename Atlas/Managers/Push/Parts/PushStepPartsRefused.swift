//
//  PushStepPartsRefused.swift
//  Atlas
//

import Foundation

/// App Store Connect took a step in some countries and refused it in
/// others: the change stays in Review & Push, and a retry sends only those.
struct PushStepPartsRefused: LocalizedError, Hashable, Sendable {
    var kind: PushStepParts.Kind
    var ids: [String]
    /// Apple's reason for the first of them; each one's own is in the row.
    var reason: String

    /// How many are named; more are counted.
    static let namesShown = 3

    var errorDescription: String? {
        AppleErrorCopy(
            summary: String(localized: "Apple refused \(who). The rest went in. Retry sends only what’s missing.", comment: "kind:error"),
            details: reason
        ).text
    }

    /// "Brazil and India", "12 countries".
    private var who: String {
        let parts = PushStepParts(kind)
        guard ids.count > Self.namesShown else { return ids.map(parts.name(of:)).sorted().formatted(.list(type: .and)) }
        switch kind {
        case .countries: return String(localized: "\(ids.count) countries", comment: "kind:label")
        case .languages: return String(localized: "\(ids.count) languages", comment: "kind:label")
        }
    }
}
