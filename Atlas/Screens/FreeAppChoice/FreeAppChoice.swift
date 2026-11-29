//
//  FreeAppChoice.swift
//  Atlas
//

import Foundation

/// “Which app is yours to manage on Free?” (board 102): the team's apps,
/// the most active one (the most things waiting) marked and picked first,
/// what waits in each, and the words around them. Instead of Free
/// silently keeping the first app opened.
struct FreeAppChoice: Equatable, Sendable {
    let options: [FreeAppOption]
    /// Free's app so far, when Settings asked to switch.
    var currentID: StoreApp.ID?

    /// The app with the most things waiting; nil when nothing waits
    /// anywhere (or nothing is known yet). Ties go to the first listed.
    var mostActiveID: StoreApp.ID? {
        var best: FreeAppOption?
        for option in options where (option.waitingCount ?? 0) > (best?.waitingCount ?? 0) {
            best = option
        }
        return best?.id
    }

    /// Picked as the screen opens: Free's app so far, else the most
    /// active app, else the first.
    var preselectedID: StoreApp.ID? {
        if let currentID, options.contains(where: { $0.id == currentID }) { return currentID }
        return mostActiveID ?? options.first?.id
    }

    /// What waits in `option`: “8 things need you”, “Nothing needs you”;
    /// nil while unknown.
    static func line(for option: FreeAppOption) -> String? {
        guard let count = option.waitingCount else { return nil }
        switch count {
        case 0: return String(localized: "Nothing needs you", comment: "kind:status")
        case 1: return String(localized: "1 thing needs you", comment: "kind:status")
        default: return String(localized: "\(count) things need you", comment: "kind:status")
        }
    }

    /// VoiceOver: “Alba. 8 things need you” (selected is the row's trait).
    static func accessibilityText(for option: FreeAppOption) -> String {
        guard let line = line(for: option) else { return option.name }
        return "\(option.name). \(line)"
    }

    /// “Atlas reads all 4 apps; Free changes only the one you pick.”
    var footer: String {
        String(localized: "Atlas reads all \(options.count) apps; Free changes only the one you pick.", comment: "kind:footnote")
    }

    /// Manage Alba.
    static func manageTitle(_ name: String) -> String {
        String(localized: "Manage \(name)", comment: "kind:button")
    }

    /// The app the library opens on after loading: in Free while the
    /// choice is still to make, none (the choice shows); in Free with an
    /// app picked, that one; otherwise the first.
    static func initialSelection(apps: [StoreApp.ID], isFree: Bool, freeAppID: StoreApp.ID?, needsChoice: Bool) -> StoreApp.ID? {
        guard isFree else { return apps.first }
        if needsChoice { return nil }
        if let freeAppID, apps.contains(freeAppID) { return freeAppID }
        return apps.first
    }
}
