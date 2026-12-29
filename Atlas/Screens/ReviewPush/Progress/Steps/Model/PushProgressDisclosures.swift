//
//  PushProgressDisclosures.swift
//  Atlas
//

import Foundation

/// Which rows and steps of a push are open: what the person opened or
/// closed, and what each starts as until then.
struct PushProgressDisclosures: Hashable {
    private var chosen: [String: Bool] = [:]

    func isOpen(_ id: String, startsOpen: Bool) -> Bool {
        chosen[id] ?? startsOpen
    }

    mutating func toggle(_ id: String, startsOpen: Bool) {
        chosen[id] = !isOpen(id, startsOpen: startsOpen)
    }

    /// A step's ID beside its row's.
    static func stepID(_ step: PushProgressStep.ID, of row: String) -> String {
        "\(row)#\(step)"
    }
}
