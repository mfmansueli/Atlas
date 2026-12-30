//
//  ActivityLine.swift
//  Atlas
//

import Foundation

/// One line of Settings → Privacy & Data → Activity: a push, a campaign
/// link made in Atlas, or a call an assistant made, newest first.
struct ActivityLine: Identifiable, Hashable, Codable, Sendable {
    enum Kind: String, Codable, Sendable {
        case push
        case assistant
        /// A campaign link: an address kept on this Mac, not sent anywhere.
        case link

        var systemImage: String {
            switch self {
            case .push: "arrow.up.circle"
            case .assistant: "sparkles"
            case .link: "link"
            }
        }
    }

    var id: String
    var date: Date
    var kind: Kind
    var title: String
    var detail: String

    /// Every push, campaign link and assistant call, newest first.
    static func lines(pushes: [PushRecord], calls: [MCPLogEntry], links: [StoreApp.ID: AppCampaignLinks] = [:]) -> [ActivityLine] {
        let pushed = pushes.map { record in
            let failed = record.failedCount
            let detail = failed > 0
                ? String(localized: "\(record.succeededCount) pushed, \(failed) not pushed")
                : String(localized: "\(record.succeededCount) pushed")
            return ActivityLine(
                id: "push-\(record.id)", date: record.date, kind: .push,
                title: "\(record.appName): \(record.title)", detail: detail
            )
        }
        let called = calls.map { entry in
            ActivityLine(
                id: "call-\(entry.id)", date: entry.date, kind: .assistant,
                title: "\(entry.client): \(entry.tool)",
                detail: [entry.outcome.title, entry.target, entry.reason].compactMap(\.self).filter { !$0.isEmpty }.joined(separator: " · ")
            )
        }
        let made = links.flatMap { appID, app in
            app.links.map { link in
                ActivityLine(
                    id: "link-\(appID)-\(link.id)", date: link.madeOn, kind: .link,
                    title: String(localized: "\(app.appName): campaign link “\(link.name)”", comment: "kind:row-title · Activity: the app, then the link's name"),
                    detail: link.page.map { String(localized: "Opens \($0.name)", comment: "kind:caption · Activity: a campaign link's product page") }
                        ?? String(localized: "Opens the app’s page", comment: "kind:caption · Activity: a campaign link to the default page")
                )
            }
        }
        return (pushed + called + made).sorted { $0.date > $1.date }
    }

    /// Export…: the lines as pretty JSON.
    static func exportData(_ lines: [ActivityLine]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(lines)
    }
}
