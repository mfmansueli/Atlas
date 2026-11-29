//
//  OwnTrafficSuspect+Text.swift
//  Atlas
//

import Foundation

/// "Is this you?"'s words (board 96, each string's kind as the handoff
/// table gives it).
extension OwnTrafficSuspect {
    /// "Italy".
    var name: String { AnalyticsDataset.territoryName(territory) }

    static var cardTitle: String {
        String(localized: "Is this you?", comment: "kind:card-title · Analytics own traffic")
    }

    /// "Italy’s page views look like your own".
    var title: String {
        String(localized: "\(name)’s page views look like your own", comment: "kind:title · Analytics own traffic")
    }

    /// "26 of 88 search impressions opened the page in Italy; elsewhere 1
    /// in 27."
    var why: String {
        let (count, total) = (AnalyticsText.count(pageViews), AnalyticsText.count(impressions))
        let elsewhere = AnalyticsText.count(TwoPathText.oneIn(restRate) ?? 1)
        return String(
            localized: "\(count) of \(total) search impressions opened the page in \(name); elsewhere 1 in \(elsewhere).",
            comment: "kind:why · Analytics own traffic"
        )
    }

    var leaveOutTitle: String {
        String(localized: "Leave \(name) Out", comment: "kind:button · Row action (tint)")
    }

    static var realTrafficTitle: String {
        String(localized: "It’s Real Traffic", comment: "kind:button · Row action (neutral)")
    }

    /// VoiceOver: "Is this you? Italy’s page views look like your own.
    /// Fairly sure".
    var spoken: String {
        String(localized: "Is this you? \(title). \(sureness.word)", comment: "kind:accessibility-label · Analytics own traffic")
    }

    /// Why?: the evidence, then what leaving it out changes.
    var details: [TwoPathFact] {
        var facts = [
            TwoPathFact(
                label: name,
                value: String(
                    localized: "\(TwoPathText.percent(rate)) of search impressions opened the page",
                    comment: "kind:detail · Analytics own traffic"
                )
            ),
            TwoPathFact(
                label: String(localized: "Everywhere else", comment: "kind:label · Analytics own traffic details"),
                value: String(
                    localized: "\(TwoPathText.percent(restRate)): \(name) is \(Self.times(ratio)) higher",
                    comment: "kind:detail · Analytics own traffic"
                )
            ),
        ]
        if regionMatches {
            facts.append(TwoPathFact(
                label: String(localized: "This Mac", comment: "kind:label · Analytics own traffic details"),
                value: String(localized: "Region set to \(name)", comment: "kind:detail · Analytics own traffic")
            ))
        }
        if let ratings = ratingsText {
            facts.append(TwoPathFact(label: String(localized: "Ratings", comment: "kind:label · Analytics own traffic details"), value: ratings))
        }
        if fewDownloads {
            facts.append(TwoPathFact(
                label: String(localized: "Downloads", comment: "kind:label · Analytics own traffic details"),
                value: String(
                    localized: "\(AnalyticsText.count(downloads)) of \(AnalyticsText.count(pageViews)) page views downloaded",
                    comment: "kind:detail · Analytics own traffic"
                )
            ))
        }
        facts.append(TwoPathFact(
            label: String(localized: "If you leave it out", comment: "kind:label · Analytics own traffic details"),
            value: String(localized: "Only Atlas changes: Apple’s reports keep \(name)", comment: "kind:detail · Analytics own traffic")
        ))
        return facts
    }

    /// "Both ratings (5 ★) come from Italy".
    var ratingsText: String? {
        guard ratingsComeFromIt else { return nil }
        let stars = ratingsAverage.map { " (\(RatingsSummary.starsText($0)))" } ?? ""
        if ratingsFromIt == ratingsTotal {
            switch ratingsTotal {
            case 1: return String(localized: "The only rating\(stars) comes from \(name)", comment: "kind:detail · Analytics own traffic")
            case 2: return String(localized: "Both ratings\(stars) come from \(name)", comment: "kind:detail · Analytics own traffic")
            default:
                return String(localized: "All \(AnalyticsText.count(ratingsTotal)) ratings\(stars) come from \(name)", comment: "kind:detail · Analytics own traffic")
            }
        }
        let (count, total) = (AnalyticsText.count(ratingsFromIt), AnalyticsText.count(ratingsTotal))
        return String(localized: "\(count) of \(total) ratings\(stars) come from \(name)", comment: "kind:detail · Analytics own traffic")
    }

    /// "8×": whole times.
    static func times(_ value: Double) -> String {
        "\(Int(value.rounded()))×"
    }

    // MARK: - After the answer

    static func leftOutToast(_ name: String) -> String {
        String(localized: "\(name) left out of Analytics. Nothing is sent.", comment: "kind:toast · Analytics own traffic")
    }

    static func keptInToast(_ name: String) -> String {
        String(localized: "\(name) stays in. Atlas won’t ask again.", comment: "kind:toast · Analytics own traffic")
    }

    /// The quiet line: "Italy left out".
    static func leftOutLine(_ names: String) -> String {
        String(localized: "\(names) left out", comment: "kind:quiet-line · Analytics")
    }

    /// Break It Down's quiet line: "Italy left out of every total".
    static func leftOutOfTotals(_ names: String) -> String {
        String(localized: "\(names) left out of every total", comment: "kind:quiet-line · Analytics Break It Down")
    }
}
