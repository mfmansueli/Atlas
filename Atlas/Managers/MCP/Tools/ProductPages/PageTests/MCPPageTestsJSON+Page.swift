//
//  MCPPageTestsJSON+Page.swift
//  Atlas
//

import Foundation

/// The page test of the icon, screenshots and App Previews (board 122) as
/// `get_page_tests` tells it.
extension MCPPageTestsJSON {
    static func page(_ snapshot: PageTestSnapshot, suggestion: PageTestSuggestion?) -> JSONValue {
        var json: [String: JSONValue] = [
            "isOnTheAppStore": .bool(snapshot.liveVersion != nil),
            "languages": .array(snapshot.languages.map(JSONValue.string)),
            "testIcons": .array(snapshot.icons.map { .string($0.name) }),
            "maximumVersions": .int(PageTestDraft.maximumVersions),
        ]
        if let build = snapshot.buildNumber { json["buildNumber"] = .string(build) }
        if let next = snapshot.preparedVersion { json["versionInPreparation"] = .string(next.versionString) }
        json["test"] = snapshot.test.map(test) ?? .null
        json["suggestion"] = suggestion.map(Self.suggestion) ?? .null
        return .object(json)
    }

    private static func test(_ test: PageTestAtApple) -> JSONValue {
        var json: [String: JSONValue] = [
            "testId": .string(test.experiment.id),
            "name": .string(test.name),
            "stateTitle": .string(test.experiment.stateTitle),
            "percentSeeingThePageNow": .double(test.share.page),
            "versions": .array(test.versions.map { version in
                var item: [String: JSONValue] = [
                    "versionId": .string(version.id),
                    "name": .string(test.title(of: version)),
                    "percentOfPeople": .double(test.share.version),
                    "screenshots": .int(version.screenshotCount),
                    "appPreviews": .int(version.previewCount),
                    "hasHeaderOrSearchImage": .bool(version.news.artwork),
                    "iconName": version.treatment.iconName.map(JSONValue.string) ?? .null,
                ]
                if let date = version.treatment.promotedDate { item["usedOnThePage"] = .string(date.formatted(.iso8601)) }
                return .object(item)
            }),
        ]
        if let start = test.experiment.startDate { json["endsBy"] = .string(PageTestDays(start: start).end.formatted(.iso8601)) }
        return .object(json)
    }

    static func suggestion(_ suggestion: PageTestSuggestion) -> JSONValue {
        var json: [String: JSONValue] = [
            "proposalId": .string(suggestion.id),
            "status": "pending",
            "client": .string(suggestion.client),
            "reason": .string(suggestion.why),
            "receivedAt": .string(suggestion.receivedAt.formatted(.iso8601)),
        ]
        switch suggestion.action {
        case let .prepare(draft):
            json["action"] = "create"
            json["trafficProportion"] = .int(draft.trafficProportion)
            json["versions"] = .array(draft.versions.map { version in
                [
                    "name": .string(draft.title(of: version)),
                    "iconName": version.icon.map { .string($0.name) } ?? .null,
                    "sets": .array(version.sets.map { set in
                        [
                            "media": .string(set.media.rawValue), "device": set.displayType == .iPad ? "ipad" : "iphone",
                            "locale": set.locale.map(JSONValue.string) ?? .null, "files": .int(set.files.count),
                        ]
                    }),
                ]
            })
        case let .use(testID, versionID, title):
            json["action"] = "useVersion"
            json["testId"] = .string(testID)
            json["versionId"] = .string(versionID)
            json["version"] = .string(title)
        case let .stop(testID):
            json["action"] = "stop"
            json["testId"] = .string(testID)
        }
        suggestion.layers?.add(to: &json)
        return .object(json)
    }
}
