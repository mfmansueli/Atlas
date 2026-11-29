//
//  NextUpGroup.swift
//  Atlas
//

import Foundation

/// One impact level of a NextUpList (README-DS §10, §18.3): its title
/// (“Blocks App Review”, “Revenue”, “Reach”, “Polish”; nil for none) and
/// its items, newest first. The caller orders the groups by impact;
/// a repeated decision is one item with its examples.
struct NextUpGroup<Item: Identifiable>: Identifiable {
    var title: String?
    var items: [Item]

    /// The title, or the first item's id for an untitled group.
    var id: String { title ?? items.first.map { "\($0.id)" } ?? "" }

    /// The groups cut to `limit` items in order, dropping groups left
    /// empty, and how many items that hides (“Show N More”).
    static func limited(_ groups: [Self], to limit: Int) -> (shown: [Self], hiddenCount: Int) {
        var room = max(0, limit)
        var shown: [Self] = []
        var hidden = 0
        for group in groups {
            let kept = Array(group.items.prefix(room))
            hidden += group.items.count - kept.count
            room -= kept.count
            if !kept.isEmpty { shown.append(Self(title: group.title, items: kept)) }
        }
        return (shown, hidden)
    }

    /// Every item of `groups`, in order.
    static func itemCount(_ groups: [Self]) -> Int {
        groups.reduce(0) { $0 + $1.items.count }
    }
}

extension NextUpGroup: Sendable where Item: Sendable {}
