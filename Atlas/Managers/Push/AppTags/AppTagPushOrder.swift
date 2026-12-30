//
//  AppTagPushOrder.swift
//  Atlas
//

import Foundation

/// A push shows tags before it hides others, app by app, so a hide never
/// stops for a tag that the same push was about to show. They keep the
/// places App Tags changes had in the push; everything else stays put.
enum AppTagPushOrder {
    static func sorted(_ changes: [PendingChange]) -> [PendingChange] {
        var places: [StoreApp.ID: [Int]] = [:]
        for index in changes.indices where AppTagWrite(changes[index]) != nil {
            places[changes[index].appID, default: []].append(index)
        }
        var ordered = changes
        for indices in places.values where indices.count > 1 {
            let tags = indices.map { changes[$0] }
            let shows = tags.filter { AppTagWrite($0)?.isShown == true }
            let hides = tags.filter { AppTagWrite($0)?.isShown == false }
            for (index, change) in zip(indices, shows + hides) {
                ordered[index] = change
            }
        }
        return ordered
    }
}
