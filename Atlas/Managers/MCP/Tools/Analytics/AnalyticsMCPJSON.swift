//
//  AnalyticsMCPJSON.swift
//  Atlas
//

import Foundation

/// How the analytics tools write numbers: counts, and each rate with its
/// 90% range and whether it means anything. `sureness` is always how sure
/// the claim is (sure, fairlySure, notVerySure): a rate's standing against
/// its average, a comparison's verdict; `precision` is how tight a range is.
enum AnalyticsMCPJSON {
    static func rate(_ rate: AnalyticsRate) -> JSONValue {
        switch rate {
        case .missing:
            return ["status": "missing"]
        case let .tooFew(count, total):
            var object: [String: JSONValue] = ["status": "tooFewToTell", "count": .int(count), "of": .int(total)]
            if let bound = rate.upperBound {
                object["below90"] = .double(rounded(bound))
                object["sureness"] = sureness(.notVerySure)
            }
            return .object(object)
        case let .moreThanTotal(count, total):
            return ["status": "moreThanTotal", "count": .int(count), "of": .int(total)]
        case let .measured(measured):
            var object: [String: JSONValue] = [
                "status": "measured",
                "rate": .double(rounded(measured.value)),
                "count": .int(measured.count),
                "of": .int(measured.total),
                "low90": .double(rounded(measured.low)),
                "high90": .double(rounded(measured.high)),
                "sureness": sureness(measured.howSure),
                "precision": sureness(measured.precision),
            ]
            if let standing = measured.standing { object["againstAverage"] = .string(standing.rawValue) }
            if let reference = measured.reference { object["comparedWith"] = .double(rounded(reference)) }
            return .object(object)
        }
    }

    static func comparison(_ comparison: PeriodComparison?) -> JSONValue {
        guard let comparison else { return .null }
        var object: [String: JSONValue] = ["outcome": outcome(comparison.outcome)]
        if let points = comparison.points { object["points"] = .double((points * 100).rounded() / 100) }
        if let howSure = comparison.outcome.howSure {
            object["sureness"] = sureness(howSure)
            object["z"] = .double((comparison.zScore * 100).rounded() / 100)
        }
        return .object(object)
    }

    /// A count against the previous period's (Poisson): `change` only when
    /// it's real.
    static func countComparison(_ comparison: CountComparison?) -> JSONValue {
        guard let comparison else { return .null }
        var object: [String: JSONValue] = ["outcome": outcome(comparison.outcome)]
        if let change = comparison.change, comparison.isReal { object["change"] = .double(rounded(change)) }
        if let howSure = comparison.howSure { object["sureness"] = sureness(howSure) }
        return .object(object)
    }

    static func outcome(_ outcome: ComparisonOutcome) -> JSONValue {
        switch outcome {
        case .tooFew: "tooFewToTell"
        case .same: "aboutTheSame"
        case .higher(.sure): "higherSure"
        case .higher(.fairlySure): "higherFairlySure"
        case .lower(.sure): "lowerSure"
        case .lower(.fairlySure): "lowerFairlySure"
        }
    }

    /// "sure", "fairlySure" or "notVerySure".
    static func sureness(_ howSure: HowSure) -> JSONValue {
        switch howSure {
        case .sure: "sure"
        case .fairlySure: "fairlySure"
        case .notVerySure: "notVerySure"
        }
    }

    static func count(_ value: Int?) -> JSONValue {
        value.map(JSONValue.int) ?? .null
    }

    static func dollars(_ value: Decimal?) -> JSONValue {
        value.map { .double((NSDecimalNumber(decimal: $0).doubleValue * 100).rounded() / 100) } ?? .null
    }

    static func period(_ period: AnalyticsPeriod) -> JSONValue {
        ["from": .string(period.first.iso), "through": .string(period.last.iso), "days": .int(period.length)]
    }

    static func totals(_ totals: FunnelTotals) -> [String: JSONValue] {
        var object: [String: JSONValue] = [
            "impressions": count(totals.impressions),
            "pageViews": count(totals.pageViews),
            "downloads": count(totals.downloads),
            "trialStarts": count(totals.trials),
            "paidStarts": count(totals.paid),
            "paidFromTrial": count(totals.paidFromTrial),
            "trialsEnded": count(totals.trialsEnded),
            "directPurchases": count(totals.directPurchases),
            "paidFromOffers": count(totals.paidFromOffers),
            "subscriptionStarts": count(totals.starts),
            "proceedsUSD": dollars(totals.proceeds),
        ]
        if let inputs = totals.inputs { object["inputs"] = self.inputs(inputs) }
        return object
    }

    /// Where Get was tapped and downloads began: straight from the results
    /// or from the page. Null counts when some days were read before Atlas
    /// kept them.
    static func inputs(_ inputs: EngagementInputs) -> JSONValue {
        guard inputs.isComplete else {
            return [
                "getTaps": .null, "downloadsWithoutPage": .null, "mediaViews": .null, "unique": .null,
                "note": "Some of these days were read before Atlas kept Get taps; the next refresh reads them again.",
            ]
        }
        return [
            "getTaps": ["straightFromResults": .int(inputs.getTapsFromResults), "fromThePage": .int(inputs.getTapsOnPage)],
            "downloadsWithoutPage": .int(inputs.downloadsWithoutPage),
            "mediaViews": .int(inputs.mediaViews),
            "unique": ["impressions": .int(inputs.uniqueImpressions), "pageViews": .int(inputs.uniquePageViews)],
        ]
    }

    /// Why downloads per page view is missing or has no comparison; empty
    /// when every day of `periods` says which downloads opened the page.
    static func unknownNotes(_ periods: FunnelTotals?...) -> [JSONValue] {
        guard periods.contains(where: { $0?.lacksPageDownloads == true }) else { return [] }
        return ["""
        Downloads per page view is missing, or not compared, because some of these days were read before Atlas counted the \
        downloads that never opened the page; the next refresh reads them again if Apple still has them. Don't work it out \
        from downloads and pageViews: that counts downloads the page had no part in. Downloads per impression still holds.
        """]
    }

    /// The newest days, still arriving: their counts can still rise.
    static func arriving(_ dataset: AnalyticsDataset) -> JSONValue {
        guard let arriving = dataset.arriving else { return .null }
        return period(arriving)
    }

    static func finding(_ finding: AnalyticsFinding, state: AnalyticsFindingsState) -> JSONValue {
        var json: [String: JSONValue] = [
            "id": .string(finding.id),
            "source": .string(finding.source.title),
            "area": .string(finding.area.rawValue),
            "title": .string(finding.title),
            "why": .string(finding.why),
            "howSure": .string(finding.surenessDetail),
            "sureness": sureness(finding.sureness),
            "isNew": .bool(state.isNew(finding)),
        ]
        if let details = finding.details { json["details"] = .string(details) }
        if let size = finding.size { json["aboutAMonth"] = ["amount": .int(size.rounded), "of": .string(size.unit.rawValue)] }
        return .object(json)
    }

    /// A rate that fell because of where people came from, while no source
    /// got worse.
    static func channelMix(_ mix: ChannelMix?) -> JSONValue {
        guard let mix else { return .null }
        return [
            "rate": .string(mix.rate.rawValue),
            "before": .double(rounded(mix.before)),
            "now": .double(rounded(mix.now)),
            "sureness": sureness(mix.howSure),
            "source": .string(mix.source),
            "sourceShareBefore": .double(rounded(mix.shareBefore)),
            "sourceShareNow": .double(rounded(mix.shareNow)),
        ]
    }

    private static func rounded(_ value: Double) -> Double {
        (value * 10000).rounded() / 10000
    }
}
