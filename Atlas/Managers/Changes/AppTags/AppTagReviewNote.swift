//
//  AppTagReviewNote.swift
//  Atlas
//

import Foundation

/// The line under "App Information · App Tags" in Review & Push when the
/// same push changes the English (U.S.) texts, which Apple makes the tags
/// from.
enum AppTagReviewNote {
    /// Nil when `group` has no tags, or no such text goes with it.
    static func text(for group: [PendingChange], pushing changes: [PendingChange]) -> String? {
        guard let tag = group.first(where: { $0.appTag != nil }), changes.contains(where: { isSourceText($0, appID: tag.appID) }) else { return nil }
        return String(localized: "Apple may change the tags.", comment: "kind:description · Review & Push, the English texts change in the same push")
    }

    /// One of the Store Page's English (U.S.) texts, not its links.
    static func isSourceText(_ change: PendingChange, appID: StoreApp.ID) -> Bool {
        guard change.appID == appID, change.section == .storePage else { return false }
        let id = change.id
        guard id.hasPrefix("storePage.\(appID).version.") || id.hasPrefix("storePage.\(appID).appInfo.") else { return false }
        let parts = id.split(separator: ".")
        guard parts.dropLast().last.map(String.init) == StoreLocale.englishUS.code, let last = parts.last.map(String.init) else { return false }
        return last == ListingChangeBuilder.newLocaleSuffix || ListingField(rawValue: last)?.isURL == false
    }
}
