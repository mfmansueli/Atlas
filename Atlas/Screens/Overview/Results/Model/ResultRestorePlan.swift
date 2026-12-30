//
//  ResultRestorePlan.swift
//  Atlas
//

import Foundation

/// What Restore… asks before it queues (README-DS §9 level 3, board 98):
/// what goes back, who sees it, when, and how to undo. Restoring only puts
/// the old value in Review & Push; nothing is sent.
struct ResultRestorePlan: Identifiable, Hashable, Sendable {
    /// One line of the sheet: "When · After Apple approves 1.2.2".
    struct Line: Hashable, Sendable {
        var label: String
        var value: String
    }

    var change: MeasuredChange
    var appName: String

    var id: String { change.id }

    private var before: String { ResultReading.dayText(change.date) }

    /// "Restore the Screenshots from before Nov 17?"
    var title: String {
        String(localized: "Restore the \(change.shortTitle) from before \(before)?", comment: "kind:sheet-title · Results, Restore")
    }

    /// "English (U.S.) goes back to what was live before Nov 17."
    var subtitle: String {
        String(localized: "\(languages) goes back to what was on the App Store before \(before).", comment: "kind:description · Results, Restore")
    }

    var languages: String {
        let names = change.localeCodes.map { StoreLocaleCatalog.locale(code: $0)?.name ?? $0 }
        switch names.count {
        case 0: return appName
        case 1...3: return names.formatted(.list(type: .and))
        default: return String(localized: "\(names.count) languages", comment: "kind:other · Results, Restore")
        }
    }

    /// The level 3 sheet's four lines.
    var lines: [Line] {
        [
            Line(label: String(localized: "What", comment: "kind:label · confirmation sheet"), value: change.title),
            Line(
                label: String(localized: "Who sees it", comment: "kind:label · confirmation sheet"),
                value: String(localized: "Everyone who opens \(appName) on the App Store in \(languages)", comment: "kind:description · Results, Restore")
            ),
            Line(label: String(localized: "When", comment: "kind:label · confirmation sheet"), value: when),
            Line(
                label: String(localized: "Undo", comment: "kind:label · confirmation sheet"),
                value: String(localized: "Remove it from Review & Push before you push.", comment: "kind:description · Results, Restore")
            ),
        ]
    }

    private var when: String {
        change.versionID == nil
            ? String(localized: "When you push it from Review & Push", comment: "kind:description · Results, Restore")
            : String(localized: "After Apple approves the next version", comment: "kind:description · Results, Restore")
    }

    /// Under the lines.
    var note: String {
        String(localized: "Results starts again on the day the old one goes live.", comment: "kind:hint · Results, Restore")
    }

    /// "Restore Screenshots".
    var confirmTitle: String {
        String(localized: "Restore \(change.shortTitle)", comment: "kind:button · Results, Restore")
    }

    /// The detail's footer: "Restoring puts the earlier screenshots in
    /// Review & Push. Nothing is sent yet."
    var footer: String {
        String(
            localized: "Restoring puts the earlier \(ResultWords.plainName(change.kind)) in Review & Push. Nothing is sent yet.",
            comment: "kind:hint · Results detail"
        )
    }
}
