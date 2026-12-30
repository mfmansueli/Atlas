//
//  KeyAccessCheck.swift
//  Atlas
//

import Foundation

/// What Connect or "Test Connection" found out about a key: it works, how
/// many apps it sees, how fast Apple answered, and whether it can read Sales
/// and Trends.
struct KeyAccessCheck: Codable, Hashable, Sendable {
    var appCount: Int
    /// The round trip of the apps request.
    var milliseconds: Int
    var salesAccess: SalesAccess
    var date: Date
    /// The first apps' names, as the apps request returned them (nil in
    /// checks saved before they were kept).
    var appNames: [String]?
    /// The team's name from its certificates, when the check looked it up
    /// ("Add Another Key…" does, to name the team it adds).
    var teamName: String?

    /// "Connected · 6 apps · checked just now".
    func connectionSummary(now: Date = .now) -> String {
        String(localized: "Connected · \(appsText) · \(checkedText(now: now))", comment: "kind:done-state · apps, then when it was checked")
    }

    /// "6 apps".
    var appsText: String {
        appCount == 1 ? String(localized: "1 app") : String(localized: "\(appCount) apps")
    }

    /// "checked just now", "checked 3 hours ago".
    private func checkedText(now: Date) -> String {
        guard now.timeIntervalSince(date) >= 60 else { return String(localized: "checked just now", comment: "kind:done-state") }
        let style = Date.AnchoredRelativeFormatStyle(anchor: date, presentation: .named, unitsStyle: .wide)
        return String(localized: "checked \(now.formatted(style))", comment: "kind:done-state · then “2 hours ago”")
    }

    /// The role line under a saved key. An individual key says what it
    /// can't read, since no role changes that.
    func salesSummary(for kind: AppStoreConnectKeyKind = .team) -> String {
        guard kind.canReadSales else {
            return String(localized: "No sales or subscribers: Apple keeps them for team keys", comment: "kind:note")
        }
        return switch salesAccess {
        case .readable: String(localized: "Can manage apps and read Sales and Trends")
        case .notAllowed: String(localized: "Can’t read Sales and Trends, so price suggestions use purchasing power only")
        case .unknown: String(localized: "Couldn’t check access to Sales and Trends")
        }
    }
}
