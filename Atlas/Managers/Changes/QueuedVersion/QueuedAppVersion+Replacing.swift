//
//  QueuedAppVersion+Replacing.swift
//  Atlas
//

import Foundation

// The IDs that take a queued version's placeholders' place, in the changes
// written for it.
extension QueuedAppVersion {
    /// Every placeholder of this version becoming `new`'s: another number,
    /// before App Store Connect has either.
    func tokenReplacements(for new: QueuedAppVersion) -> [String: String] {
        // `{queuedVersion:IOS:1.4}` and `{queuedVersion:IOS:1.4:…}`.
        let old = versionToken.dropLast()
        let renumbered = new.versionToken.dropLast()
        return ["\(old)}": "\(renumbered)}", "\(old):": "\(renumbered):"]
    }

    /// The version, its localizations and its app info's as App Store
    /// Connect made them.
    func tokenReplacements(with ids: ListingResourceIDs) -> [String: String] {
        var replacements = [versionToken: ids.versionID, appInfoToken: ids.appInfoID]
        for (locale, id) in ids.versionLocalizations {
            replacements[localizationToken(locale)] = id
        }
        for (locale, id) in ids.appInfoLocalizations {
            replacements[appInfoLocalizationToken(locale)] = id
        }
        return replacements
    }

    /// The same from App Information, which also reads its App Review
    /// details and its age rating declaration.
    func tokenReplacements(with ids: AppInformationResourceIDs) -> [String: String] {
        var replacements = [appInfoToken: ids.appInfoID]
        replacements[versionToken] = ids.versionID
        replacements[reviewDetailToken] = ids.reviewDetailID
        replacements[ageRatingToken] = ids.ageRatingDeclarationID
        return replacements
    }
}
