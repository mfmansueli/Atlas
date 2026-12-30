//
//  PushRecord+Title.swift
//  Atlas
//

import Foundation

extension PushRecord {
    /// What a push changed, as Activity titles it: "Store Page · 24 texts in
    /// 8 locales", "Subscription Pricing · Mexico, Türkiye, India" or
    /// "Subscription Pricing · 14 territories".
    static func title(for changes: [PendingChange]) -> String {
        let changes = ChangeCount.counted(changes)
        let order = AppWorkspaceSection.allCases
        let sections = Array(Set(changes.map(\.section))).sorted { order.firstIndex(of: $0) ?? 0 < order.firstIndex(of: $1) ?? 0 }
        guard sections.count == 1, let section = sections.first else {
            let names = sections.map(\.fullTitle).formatted(.list(type: .and))
            return String(localized: "\(names) · \(changes.count) changes")
        }
        return "\(section.fullTitle) · \(detail(for: changes, in: section))"
    }

    private static func detail(for changes: [PendingChange], in section: AppWorkspaceSection) -> String {
        switch section {
        case .subscriptionPricing:
            let territories = unique(changes.map(\.title))
            if territories.count <= 3 { return territories.joined(separator: ", ") }
            return String(localized: "\(territories.count) territories")
        case .storePage where changes.allSatisfy { $0.id.hasPrefix(NewAppVersionChangeBuilder.idPrefix) }:
            // "Version 1.5", "Version 1.5 · macOS".
            return changes.map(\.title).formatted(.list(type: .and))
        case .storePage:
            // Titles read "German · Subtitle"; the locale comes first.
            let locales = unique(changes.map { $0.title.components(separatedBy: " · ").first ?? $0.title })
            let texts = changes.count == 1 ? String(localized: "1 text") : String(localized: "\(changes.count) texts")
            let inLocales = locales.count == 1 ? String(localized: "1 locale") : String(localized: "\(locales.count) locales")
            return String(localized: "\(texts) in \(inLocales)")
        case .screenshots:
            return changes.count == 1 ? changes[0].title : String(localized: "\(changes.count) screenshots")
        case .appInformation, .overview, .analytics, .reviews, .inAppEvents, .productPages:
            return changes.count == 1 ? changes[0].title : String(localized: "\(changes.count) fields")
        case .nominations:
            // "Nominations · Lumen 1.4: Weekly reflections", "2 nominations".
            let names = unique(changes.map { $0.group.components(separatedBy: " · ").dropFirst().joined(separator: " · ") })
            if names.count == 1, let name = names.first, !name.isEmpty { return name }
            return String(localized: "\(names.count) nominations", comment: "kind:other")
        }
    }

    private static func unique(_ values: [String]) -> [String] {
        var seen: Set<String> = []
        return values.filter { seen.insert($0).inserted }
    }
}
