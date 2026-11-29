//
//  ReviewRiskGrouping.swift
//  Atlas
//

import Foundation

/// The same risk in several languages as one: "What’s New names version
/// 1.2.1 · 14 languages", its evidence one place per language, instead of
/// fourteen rows that each say the same thing (Alba, Nov 2026).
///
/// Risks group when they're one check's, at one level, with the same why
/// and fix, each in one language whose name ends its title (“… ·
/// Italian”), and their subjects differ only by that language. The group
/// keeps the members' place in the list; its id is the subject without
/// the language, so dismissing it sticks while the risk stays in two
/// languages or more.
enum ReviewRiskGrouping {
    /// One risk, or the risks that say the same thing in other languages.
    static func grouped(_ risks: [ReviewRisk]) -> [ReviewRisk] {
        var order: [Key] = []
        var members: [Key: [ReviewRisk]] = [:]
        var singles: [Int: ReviewRisk] = [:]
        for (index, risk) in risks.enumerated() {
            guard let key = Key(risk) else {
                singles[index] = risk
                order.append(Key(single: index))
                continue
            }
            if members[key] == nil { order.append(key) }
            members[key, default: []].append(risk)
        }
        var usedIDs: Set<String> = []
        return order.compactMap { key in
            if let index = key.single { return singles[index] }
            guard let group = members[key] else { return nil }
            guard group.count > 1 else { return group.first }
            var risk = merge(group, key: key)
            if !usedIDs.insert(risk.id).inserted { risk.id += "+\(group[0].evidence.first?.locale ?? "")" }
            return risk
        }
    }

    /// The risk with its title's language taken off, or nil when its title
    /// doesn't end with its one language's name.
    static func baseTitle(of risk: ReviewRisk) -> String? {
        guard let locale = locale(of: risk) else { return nil }
        let suffix = " · " + ReviewRiskTextExcerpt.localeName(locale)
        guard risk.title.hasSuffix(suffix) else { return nil }
        return String(risk.title.dropLast(suffix.count))
    }

    // MARK: - Private

    /// The one language every evidence item is in; nil for a risk about
    /// the whole app or several languages.
    private static func locale(of risk: ReviewRisk) -> String? {
        let locales = Set(risk.evidence.compactMap(\.locale))
        guard locales.count == 1, risk.evidence.allSatisfy({ $0.locale != nil }) else { return nil }
        return locales.first
    }

    private static func merge(_ group: [ReviewRisk], key: Key) -> ReviewRisk {
        var risk = group[0]
        let locales = group.compactMap(locale(of:))
        risk.id = "\(risk.check.rawValue):\(key.subject)"
        risk.title = String(
            localized: "\(key.title) · \(locales.count) languages",
            comment: "kind:title · an App Review risk repeated in several languages, e.g. “Pricing in Description · 14 languages”"
        )
        risk.evidence = group.flatMap(\.evidence)
        risk.howSure = group.map(\.howSure).min() ?? risk.howSure
        if risk.fix.arguments["locale"] != nil {
            risk.fix.arguments["locale"] = nil
            risk.fix.arguments["locales"] = locales.joined(separator: ",")
        }
        return risk
    }

    /// What risks share to be one: everything but the language.
    private struct Key: Hashable {
        var check: String
        var level: ReviewRiskLevel?
        /// The subject without the language: "whatsNew.otherVersion".
        var subject: String
        var title: String
        var why: String
        var fix: String
        /// A risk that doesn't group, by its place in the list.
        var single: Int?

        init?(_ risk: ReviewRisk) {
            guard let locale = ReviewRiskGrouping.locale(of: risk), let title = ReviewRiskGrouping.baseTitle(of: risk) else { return nil }
            let subject = risk.id.dropFirst(risk.check.rawValue.count + 1)
                .split(separator: ".", omittingEmptySubsequences: false)
                .filter { $0 != Substring(locale) }
                .joined(separator: ".")
            check = risk.check.rawValue
            level = risk.level
            self.subject = subject
            self.title = title
            why = risk.why
            fix = [risk.fix.advice, risk.fix.tool ?? ""].joined(separator: "|")
            single = nil
        }

        init(single index: Int) {
            check = ""
            subject = ""
            title = ""
            why = ""
            fix = ""
            single = index
        }
    }
}
