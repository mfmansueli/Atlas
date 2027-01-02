//
//  NewSubscriptionChangeBuilder+Level.swift
//  Atlas
//

import Foundation

/// A queued new subscription's place: the group it goes into and its level
/// there, which Change Levels can move while it waits.
extension NewSubscriptionChangeBuilder {
    /// The group (`{subscriptionGroup:…}` for one the push creates), the
    /// level and the duration a queued new subscription is created with.
    static func placement(of change: PendingChange) -> (groupID: String, level: Int?, period: SubscriptionPeriod?)? {
        guard let create = change.requests.first(where: { $0.path == NewSubscriptionCreate.path }).flatMap(NewSubscriptionCreate.init),
              let attributes = attributes(of: create.request)
        else { return nil }
        let period = (attributes["subscriptionPeriod"] as? String).flatMap(SubscriptionPeriod.init(rawValue:))
        return (create.groupID, attributes["groupLevel"] as? Int, period)
    }

    /// The change with the subscription created at `level`.
    static func settingLevel(_ level: Int, in change: PendingChange) -> PendingChange {
        guard let index = change.requests.firstIndex(where: { $0.path == NewSubscriptionCreate.path }),
              var body = PushPagedRead.body(of: change.requests[index]), var data = body["data"] as? [String: Any],
              var attributes = data["attributes"] as? [String: Any]
        else { return change }
        attributes["groupLevel"] = level
        data["attributes"] = attributes
        body["data"] = data
        var change = change
        change.requests[index] = PushPagedRead.request(.post, NewSubscriptionCreate.path, body)
        let id = NewSubscriptionField.level.rawValue
        if let field = change.creation?.fields.firstIndex(where: { $0.id == id }) {
            change.creation?.fields[field].newValue = SubscriptionLevelText.level(level)
        }
        return change
    }

    private static func attributes(of request: PushRequest) -> [String: Any]? {
        (PushPagedRead.body(of: request)?["data"] as? [String: Any])?["attributes"] as? [String: Any]
    }
}
