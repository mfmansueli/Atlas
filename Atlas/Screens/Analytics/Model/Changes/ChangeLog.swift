//
//  ChangeLog.swift
//  Atlas
//

import Foundation

/// Reads Atlas's push history as the changes Analytics measures:
/// one per push and kind, newest first, each dated by the day it went
/// live (`ChangeLiveDates`; the release store's by default).
enum ChangeLog {
    private static let searchFields: Set<String> = ["name", "subtitle", "keywords"]

    static func changes(for appID: StoreApp.ID, in records: [PushRecord], liveDates: ChangeLiveDates = .current) -> [MeasuredChange] {
        records.filter { $0.appID == appID }.flatMap { changes(in: $0, liveDates: liveDates) }.sorted { $0.date > $1.date }
    }

    static func changes(in record: PushRecord, liveDates: ChangeLiveDates = .current) -> [MeasuredChange] {
        var result: [MeasuredChange] = []
        if let screenshots = record.screenshots, screenshots.pushedCount > 0, !screenshots.isRestore {
            var change = MeasuredChange(
                id: "\(record.id.uuidString).screenshots", date: record.date, kind: .screenshots,
                title: title(String(localized: "New screenshots"), locales: screenshots.locales), localeCodes: screenshots.locales
            )
            change.changeCount = screenshots.pushedCount
            result.append(dated(change, versionID: screenshots.versionID, record: record, liveDates: liveDates))
        }
        let byKind = Dictionary(grouping: record.pushed.compactMap { change in kind(of: change).map { ($0, change) } }, by: \.0)
        for kind in [ChangeKind.searchText, .pageText, .prices, .inAppTexts] {
            for (index, changes) in byVersion(byKind[kind]?.map(\.1) ?? []).enumerated() {
                let id = "\(record.id.uuidString).\(kind.rawValue)" + (index == 0 ? "" : ".\(index)")
                let change = measured(changes, kind: kind, id: id, record: record)
                result.append(dated(change, versionID: versionID(of: changes[0]), record: record, liveDates: liveDates))
            }
        }
        return result
    }

    private static func measured(_ changes: [PendingChange], kind: ChangeKind, id: String, record: PushRecord) -> MeasuredChange {
        let locales = orderedUnique(changes.compactMap(localeCode(of:)))
        var change = MeasuredChange(
            id: id, date: record.date, kind: kind, title: title(for: kind, changes: changes, locales: locales), localeCodes: locales
        )
        if changes.count == 1, kind != .prices {
            change.oldValue = changes[0].oldValue
            change.newValue = changes[0].newValue
        }
        change.changeCount = changes.count
        return change
    }

    /// One push can change the App Store version's Promotional Text and the
    /// next one's texts, which go live on different days.
    private static func byVersion(_ changes: [PendingChange]) -> [[PendingChange]] {
        let groups = Dictionary(grouping: changes, by: versionID(of:))
        return orderedUnique(changes.map { versionID(of: $0) ?? "" }).compactMap { groups[$0.isEmpty ? nil : $0] }
    }

    /// `change` dated by the day it went live, or held as waiting for its
    /// version.
    private static func dated(_ change: MeasuredChange, versionID: String?, record: PushRecord, liveDates: ChangeLiveDates) -> MeasuredChange {
        var change = change
        change.recordID = record.id
        change.versionID = versionID
        switch liveDates.live(versionID: versionID, appID: record.appID, pushedAt: record.date) {
        case let .since(date):
            change.date = date
            if date != record.date { change.pushedAt = record.date }
        case let .waiting(_, versionString):
            change.waitingVersion = versionString
        }
        return change
    }

    /// The version a Store Page text goes live with, from
    /// "storePage.<app>.version.<id>.<locale>.<field>"; nil for in-app texts,
    /// which go live when pushed. Promotional Text has the version's it was
    /// written for: the one on the App Store, where it's live at once, or
    /// the next one.
    static func versionID(of change: PendingChange) -> String? {
        let parts = change.id.split(separator: ".").map(String.init)
        guard change.id.hasPrefix("storePage."), parts.count >= 6, parts[2] == "version" else { return nil }
        return parts[3]
    }

    /// nil for changes Analytics doesn't measure (App Information,
    /// retention messages, restores of the same).
    static func kind(of change: PendingChange) -> ChangeKind? {
        switch change.section {
        case .subscriptionPricing:
            return change.id.lowercased().hasPrefix("retention") ? nil : .prices
        case .storePage:
            // "Create version 1.4": what went in it is measured, not it.
            if change.id.hasPrefix(NewAppVersionChangeBuilder.idPrefix) { return nil }
            guard change.id.hasPrefix("storePage."), !change.id.contains(".inApp.") else { return .inAppTexts }
            let field = change.id.split(separator: ".").last.map(String.init) ?? ""
            return searchFields.contains(field) ? .searchText : .pageText
        default:
            return nil
        }
    }

    /// The listing change's locale, from "storePage.<app>.version.<id>.de-DE.subtitle".
    static func localeCode(of change: PendingChange) -> String? {
        let parts = change.id.split(separator: ".").map(String.init)
        guard change.id.hasPrefix("storePage."), !change.id.contains(".inApp."), parts.count >= 2 else { return nil }
        let code = parts[parts.count - 2]
        return StoreLocaleCatalog.locale(code: code) == nil ? nil : code
    }

    private static func title(for kind: ChangeKind, changes: [PendingChange], locales: [String]) -> String {
        switch kind {
        case .prices:
            let regions = Set(changes.compactMap(\.flagRegion)).count
            return regions > 1 ? String(localized: "Prices · \(regions) countries") : String(localized: "Prices")
        case .inAppTexts:
            return changes.count == 1
                ? String(localized: "Paywall text", comment: "kind:title · a push of one in-app text, in Analytics")
                : String(localized: "Paywall text · \(changes.count) texts")
        case .searchText, .pageText:
            let fields = orderedUnique(changes.compactMap { $0.title.components(separatedBy: " · ").last })
            let what = fields.count == 1 ? String(localized: "New \(fields[0].localizedLowercase)") : String(localized: "\(fields.count) store page texts")
            return title(what, locales: locales)
        case .screenshots:
            return title(String(localized: "New screenshots"), locales: locales)
        }
    }

    private static func title(_ what: String, locales: [String]) -> String {
        switch locales.count {
        case 0: what
        case 1: "\(what) · \(StoreLocaleCatalog.locale(code: locales[0])?.name ?? locales[0])"
        default: String(localized: "\(what) · \(locales.count) languages")
        }
    }

    private static func orderedUnique(_ values: [String]) -> [String] {
        var seen: Set<String> = []
        return values.filter { seen.insert($0).inserted }
    }
}
