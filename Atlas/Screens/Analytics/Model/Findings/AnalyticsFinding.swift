//
//  AnalyticsFinding.swift
//  Atlas
//

import Foundation

/// Something the numbers say is worth changing: what was seen, the numbers
/// behind it, how sure it is, and one place to act.
struct AnalyticsFinding: Hashable, Sendable, Identifiable, Codable {
    /// Stable across downloads, so a dismissed finding stays dismissed:
    /// "territory.downloads.DE".
    var id: String
    var source: FindingSource
    var title: String
    var why: String
    var numbers: [FindingNumber] = []
    /// How sure the claim is, in the design system's fixed words.
    var sureness: HowSure
    /// The counts and range behind `sureness`.
    var surenessDetail: String
    var action: FindingAction
    var secondAction: FindingAction?
    /// When it was first seen.
    var date: Date = .now
    /// The number it rests on, to tell when a dismissed one "changed a lot".
    var signal: Double?
    /// For an assistant's finding: what it read for it (tools, reports,
    /// files), shown under the finding.
    var read: [String]?
    /// For an assistant's finding: the cause and the rest of the numbers,
    /// shown on demand. nil in findings saved before it existed.
    var details: String?
    /// For a fix in the app's own code: the change, as a short title
    /// (“Show the free week in onboarding”), for Change the App….
    var codeChange: String?
    /// Its `size` in downloads a month at the app's own rates, so findings
    /// of different units can be ordered: Next up shows the largest first.
    var gain: Double?
    /// About how much a month it's about; nil when the numbers can't say.
    var size: FindingSize?

    var area: AnalyticsArea { action.area }

    /// A step nobody passes, or a version that crashes or is deleted more:
    /// said before any size.
    var isBreaking: Bool {
        source == .builtIn && (id.hasPrefix(FindingRules.zeroPrefix) || id.hasPrefix(FindingRules.stabilityPrefix))
    }
}

extension AnalyticsFinding {
    /// Findings saved before `sureness` was a `HowSure` kept the words
    /// ("Sure", "Fairly sure", "Rough"): they're read into the fixed scale.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        source = try container.decode(FindingSource.self, forKey: .source)
        title = try container.decode(String.self, forKey: .title)
        why = try container.decode(String.self, forKey: .why)
        numbers = try container.decode([FindingNumber].self, forKey: .numbers)
        if let level = try? container.decode(HowSure.self, forKey: .sureness) {
            sureness = level
        } else {
            sureness = try Self.sureness(words: container.decode(String.self, forKey: .sureness))
        }
        surenessDetail = try container.decode(String.self, forKey: .surenessDetail)
        action = try container.decode(FindingAction.self, forKey: .action)
        secondAction = try container.decodeIfPresent(FindingAction.self, forKey: .secondAction)
        date = try container.decode(Date.self, forKey: .date)
        signal = try container.decodeIfPresent(Double.self, forKey: .signal)
        read = try container.decodeIfPresent([String].self, forKey: .read)
        details = try container.decodeIfPresent(String.self, forKey: .details)
        codeChange = try container.decodeIfPresent(String.self, forKey: .codeChange)
        gain = try container.decodeIfPresent(Double.self, forKey: .gain)
        size = try container.decodeIfPresent(FindingSize.self, forKey: .size)
    }

    /// The old words, or MCP's codes, on the fixed scale; anything else is
    /// Not very sure.
    static func sureness(words: String) -> HowSure {
        switch words.trimmingCharacters(in: .whitespaces).lowercased() {
        case "sure", "3": .sure
        case "fairly sure", "fairlysure", "2": .fairlySure
        default: .notVerySure
        }
    }
}
