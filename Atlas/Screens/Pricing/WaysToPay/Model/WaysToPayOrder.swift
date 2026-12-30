//
//  WaysToPayOrder.swift
//  Atlas
//

import Foundation

/// Which cards the tab shows, and how: the one being edited alone; else the
/// one with new prices on their way first, and the other in one line.
struct WaysToPayOrder: Hashable, Sendable {
    let shown: [WayToPay]
    /// The card being edited.
    let editing: WayToPay?
    private let moving: Set<WayToPay>

    /// `isYearly`: only a 1-year subscription can be paid monthly.
    init(isYearly: Bool, editing: WayToPay?, moving: Set<WayToPay>) {
        self.editing = editing
        self.moving = moving
        if let editing {
            shown = [editing]
        } else {
            let ways = isYearly ? WayToPay.allCases : [.groups]
            shown = ways.filter(moving.contains) + ways.filter { !moving.contains($0) }
        }
    }

    func isCompact(_ way: WayToPay) -> Bool {
        editing == nil && !moving.isEmpty && !moving.contains(way)
    }
}
