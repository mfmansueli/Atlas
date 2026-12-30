//
//  InAppTextGroup.swift
//  Atlas
//

import Foundation

/// A subscription group, whose display name is localized in the In-App
/// Texts matrix.
struct InAppTextGroup: Identifiable, Hashable, Sendable {
    /// `group` when the app has one group, else `group:<resourceID>`. A
    /// product ID never has a colon, so the two can't be mixed up.
    let id: String
    /// The `subscriptionGroups` resource.
    let resourceID: String
    /// App Store Connect's own name for it, e.g. "Lumen Plus".
    let referenceName: String
    /// The app has other groups, so its columns say which one they're of.
    let isOneOfSeveral: Bool

    static let onlyKey = "group"

    /// The app's one group.
    static func only(_ resourceID: String, name: String = "") -> InAppTextGroup {
        InAppTextGroup(id: onlyKey, resourceID: resourceID, referenceName: name, isOneOfSeveral: false)
    }

    /// Every group the app has, in App Store Connect's order.
    static func all(_ groups: [(resourceID: String, name: String)]) -> [InAppTextGroup] {
        guard groups.count > 1 else { return groups.map { only($0.resourceID, name: $0.name) } }
        return groups.map { group in
            InAppTextGroup(id: "\(onlyKey):\(group.resourceID)", resourceID: group.resourceID, referenceName: group.name, isOneOfSeveral: true)
        }
    }
}
