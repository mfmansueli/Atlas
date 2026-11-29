//
//  MCPOfferResultsJSON.swift
//  Atlas
//

import Foundation

/// `get_offer_results`' JSON: the page's numbers, in the words the
/// assistant may quote.
enum MCPOfferResultsJSON {
    static func json(_ outcome: OfferResultsOutcome) -> [String: JSONValue] {
        switch outcome {
        case .empty:
            return ["state": "empty", "note": "No offer or price change pushed or waiting, and no trial in Apple's reports yet."]
        case .needsData:
            return ["state": "needsData", "note": "Sales and Trends or App Analytics aren't set up or haven't arrived: nothing to count yet."]
        case let .cantReadSales(unread, copy):
            var result = json(report: unread)
            result["state"] = "cantReadSales"
            result["note"] = .string(copy.summary)
            return result
        case let .ready(read):
            var result = json(report: read)
            result["state"] = "ready"
            return result
        }
    }

    private static func json(report: OfferResultsReport) -> [String: JSONValue] {
        var result: [String: JSONValue] = [
            "changes": .array(report.changes.map { change in json(change, rows: report.rows(of: change)) }),
        ]
        result["trials"] = report.trials.map(json) ?? .null
        return result
    }

    private static func json(_ summary: TrialsSummary) -> JSONValue {
        var object: [String: JSONValue] = [
            "title": .string(summary.title),
            "why": .string(summary.why),
            "from": .string(summary.period.first.iso),
            "through": .string(summary.period.last.iso),
            "tiles": .array(summary.tiles.map { tile in
                var entry: [String: JSONValue] = ["metric": .string(tile.metric.rawValue), "label": .string(tile.label), "value": .string(tile.value)]
                if let reading = tile.reading { entry.merge(json(reading)) { $1 } }
                return .object(entry)
            }),
        ]
        if let time = summary.timeToAnswer {
            object["timeToAnswer"] = [
                "weeks": time.weeks.map(JSONValue.int) ?? .null,
                "downloadsPerWeek": .double((time.downloadsPerWeek * 10).rounded() / 10),
                "text": .string(time.text),
            ]
        }
        if let changeID = summary.changeID { object["changeId"] = .string(changeID) }
        return .object(object)
    }

    private static func json(_ change: OfferResultChange, rows: [OfferResultRow]) -> JSONValue {
        var object: [String: JSONValue] = [
            "id": .string(change.id),
            "kind": .string(change.kind.rawValue),
            "title": .string(change.title),
            "state": .string(change.isQueued ? "waiting" : "pushed"),
            "rows": .array(rows.map(json)),
        ]
        if let live = change.live { object["live"] = .string(AnalyticsDay(change.windows?.firstAfter.date ?? live).iso) }
        if let product = change.product { object["productId"] = .string(product.id) }
        if !change.territories.isEmpty { object["territories"] = .array(change.territories.map { .string($0.id) }) }
        return .object(object)
    }

    private static func json(_ row: OfferResultRow) -> JSONValue {
        var object: [String: JSONValue] = ["metric": .string(row.metric.rawValue), "whatMatters": .bool(row.isWhatMatters)]
        object["before"] = row.before.map(fraction) ?? .null
        object["after"] = row.after.map(fraction) ?? .null
        if let note = row.beforeNote ?? row.afterNote { object["note"] = .string(note) }
        if let verdict = row.verdict { object["verdict"] = .string(name(verdict)) }
        if let howSure = row.howSure { object["howSure"] = .string(name(howSure)) }
        if row.verdict == .tooEarly, let day = row.day { object["day"] = .int(day) }
        return .object(object)
    }

    private static func json(_ reading: OfferReading) -> [String: JSONValue] {
        var object: [String: JSONValue] = ["count": .int(reading.after.count), "total": .int(reading.after.total)]
        if let verdict = reading.verdict { object["verdict"] = .string(name(verdict)) }
        if let howSure = reading.howSure { object["howSure"] = .string(name(howSure)) }
        if reading.isTooFew, let bound = OfferReading.bound(reading.after) { object["under"] = .double((bound * 1000).rounded() / 1000) }
        if let before = reading.before { object["before"] = fraction(before) }
        return object
    }

    private static func fraction(_ fraction: OfferFraction) -> JSONValue {
        var object: [String: JSONValue] = ["count": .int(fraction.count), "total": .int(fraction.total), "text": .string(OfferReading.text(fraction))]
        if OfferReading.isTooFew(fraction) { object["tooFew"] = true }
        return .object(object)
    }

    static func name(_ verdict: Verdict) -> String {
        switch verdict {
        case .better: "better"
        case .worse: "worse"
        case .same: "same"
        case .tooEarly: "tooEarly"
        case .waitingToGoLive: "waitingToGoLive"
        case .tooFew: "tooFew"
        case .waiting: "waiting"
        }
    }

    static func name(_ howSure: HowSure) -> String {
        switch howSure {
        case .notVerySure: "notVerySure"
        case .fairlySure: "fairlySure"
        case .sure: "sure"
        }
    }
}
