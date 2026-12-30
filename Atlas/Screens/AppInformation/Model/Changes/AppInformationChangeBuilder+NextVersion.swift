//
//  AppInformationChangeBuilder+NextVersion.swift
//  Atlas
//

import Foundation

// One version's values, written for a next version before App Store Connect
// had it: what they're compared with, and how they look once it does.
extension AppInformationChangeBuilder {
    /// A value that's the version's own. The demo password isn't here: App
    /// Store Connect doesn't give it back, so there's nothing to compare.
    private enum VersionValue {
        case copyright
        case release
        case review(AppReviewField)
    }

    /// `change`, written while its version was only on this Mac, onto what
    /// `content`'s version says, like the Store Page's texts: App Store
    /// Connect's value is the old one, checked again at the push and put
    /// back by Restore. When somebody wrote something else there than what
    /// the person started from, it asks which one to keep. Nil when the
    /// version says it already; what isn't a version's value stays as it is.
    func laying(_ change: PendingChange, on content: AppInformationContent) -> PendingChange? {
        guard let value = versionValue(of: change), Self.document(of: change) != nil else { return change }
        guard let own = rewriting(change, value, on: content) else { return change.alternative == nil ? nil : change }
        var laid = change
        laid.oldValue = own.oldValue
        laid.restoreRequests = own.restoreRequests
        laid.alternative?.restoreRequests = own.restoreRequests
        laid.conflictCheck = own.conflictCheck
        laid.remoteConflict = nil
        let there = own.conflictCheck?.expected
        if let started = change.conflictCheck ?? Self.versionCheck(of: change),
           started.differs(from: there) || Self.isAnotherDate(own, than: change, value)
        {
            laid.oldValue = change.oldValue
            laid.conflictCheck?.expected = started.expected
            laid.remoteConflict = RemoteConflict(remoteRawValue: there, remoteDisplayValue: own.oldValue)
        }
        return laid
    }

    /// The conflict check of a version's copyright, release option or App
    /// Review text that has none: queued by an Atlas that took a next
    /// version for empty. It started from the old value the row shows. Nil
    /// for everything else, and for what's never checked (the demo
    /// password, and whether sign-in is required).
    static func versionCheck(of change: PendingChange) -> ConflictCheck? {
        guard change.id.hasPrefix(idPrefix(appID: change.appID)), let path = change.requests.first?.path,
              let key = change.id.split(separator: ".").last.map(String.init) else { return nil }
        let old = change.oldValue == display(nil) ? nil : change.oldValue
        if path.hasPrefix("/v1/appStoreVersions/") {
            switch key {
            case GeneralKey.copyright:
                return attributeCheck("\(path)?fields[appStoreVersions]=copyright", key: "copyright", expected: old)
            case GeneralKey.release:
                // Any other title names the date it's released on.
                return releaseCheck(path, expected: old.map { title in ReleaseOption.allCases.first { $0.title == title } ?? .scheduled })
            default:
                return nil
            }
        }
        guard path.hasPrefix("/v1/appStoreReviewDetails/"), let field = AppReviewField(rawValue: key),
              field != .password, field != .signInRequired else { return nil }
        return attributeCheck("\(path)?fields[appStoreReviewDetails]=\(field.apiKey)", key: field.apiKey, expected: old)
    }

    /// That the version at `path` is still released like `expected`.
    static func releaseCheck(_ path: String, expected: ReleaseOption?) -> ConflictCheck {
        ConflictCheck(
            path: "\(path)?fields[appStoreVersions]=releaseType",
            keyPath: ["data", "attributes", "releaseType"],
            expected: expected?.rawValue,
            format: .releaseOption
        )
    }

    // MARK: - Helpers

    private func versionValue(of change: PendingChange) -> VersionValue? {
        switch change.id {
        case versionChangeID(.general, GeneralKey.copyright): .copyright
        case versionChangeID(.general, GeneralKey.release): .release
        default: AppReviewField.allCases.first { $0 != .password && change.id == reviewChangeID($0) }.map(VersionValue.review)
        }
    }

    /// The change that takes `content`'s version to what `change` writes;
    /// nil when it's there already.
    private func rewriting(_ change: PendingChange, _ value: VersionValue, on content: AppInformationContent) -> PendingChange? {
        switch value {
        case .copyright:
            return copyrightChange(from: content.general.copyright, to: general(content.general, with: [change]).copyright)
        case .release:
            let new = general(content.general, with: [change])
            return new.release.flatMap { option in
                releaseChange(from: (content.general.release, content.general.earliestReleaseDate), to: (option, new.earliestReleaseDate))
            }
        case let .review(field):
            return reviewFieldChange(field, from: content.review, to: review(content.review, with: [change]) { _ in nil })
        }
    }

    /// Both are released on a date, and not the same one: the check reads
    /// only how it's released.
    private static func isAnotherDate(_ own: PendingChange, than change: PendingChange, _ value: VersionValue) -> Bool {
        guard case .release = value, own.conflictCheck?.expected == ReleaseOption.scheduled.rawValue else { return false }
        return own.oldValue != change.oldValue
    }
}
