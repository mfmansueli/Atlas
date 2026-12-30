//
//  MCPCampaignLinks.swift
//  Atlas
//

import Foundation

/// How the campaign link tools write links: the ones in Analytics → Links
/// with their numbers, and the ones an assistant suggested.
enum MCPCampaignLinks {
    static func row(_ row: CampaignLinkRow) -> JSONValue {
        var object: [String: JSONValue] = [
            "name": .string(row.name),
            "opens": .string(row.opens),
            "pageId": row.pageID.map(JSONValue.string) ?? .null,
            "madeInAtlas": .bool(row.isMadeInAtlas),
            "madeOn": row.madeOn.map { .string(AnalyticsDay($0).iso) } ?? .null,
            "url": row.url.map { .string($0.absoluteString) } ?? .null,
            "pageViews": row.numbers.pageViews.map(JSONValue.int) ?? .null,
            "downloads": row.numbers.downloads.map(JSONValue.int) ?? .null,
        ]
        switch row.numbers {
        case let .counted(_, _, rate):
            object["status"] = "counted"
            object["downloadRate"] = AnalyticsMCPJSON.rate(rate)
        case .tooFew: object["status"] = "fewerThan5"
        case .waiting: object["status"] = "waiting"
        }
        return .object(object)
    }

    static func suggestion(_ suggestion: CampaignLinkSuggestion) -> JSONValue {
        [
            "name": .string(suggestion.name),
            "pageId": suggestion.page.map { .string($0.id) } ?? .null,
            "page": suggestion.page.map { .string($0.name) } ?? .null,
            "why": .string(suggestion.why),
            "client": .string(suggestion.client),
        ]
    }

    /// What every reading of the numbers has to know.
    static let numbersNote = """
    A download is a first-time download within a day of using the link; only the last link used before it counts. Apple \
    shows a campaign from 5 first-time downloads, leaves out groups under 5 and changes small numbers by about 2, so \
    fewerThan5 and waiting are never 0: say there's no number yet.
    """

    static let nameNote = """
    A name has up to 30 characters: letters A to Z without accents, digits, spaces and plain signs, with no space first \
    or last. One name, one link.
    """

    static let providerNote = """
    The account has no provider number yet, so links have no address. Apple's API doesn't give it: the person pastes \
    any campaign link from App Store Connect once, in Analytics → Links or when making the first link.
    """
}
