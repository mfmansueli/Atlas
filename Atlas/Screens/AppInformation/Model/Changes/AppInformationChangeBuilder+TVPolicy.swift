//
//  AppInformationChangeBuilder+TVPolicy.swift
//  Atlas
//

import Foundation

/// App Privacy's Apple TV Privacy Policy: one change per locale, a `PATCH`
/// of its `appInfoLocalizations` resource, like the User Privacy Choices
/// URL's. Apple gives no limit for its length.
extension AppInformationChangeBuilder {
    static let tvPolicyAttribute = "privacyPolicyText"

    static var tvPolicyTitle: String {
        String(localized: "Apple TV Privacy Policy", comment: "kind:label · App Privacy, App Store Connect’s name for the policy’s text on tvOS")
    }

    func tvPolicyChangeID(_ locale: StoreLocale) -> String {
        changeID(.appPrivacy, "tvPolicy.\(locale.code)")
    }

    /// Sets one locale's text. Nil when it's App Store Connect's already.
    func tvPolicyChange(for remote: PrivacyURLsLocale, to value: String, source: ChangeSource = .you) -> PendingChange? {
        let new = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let old = remote.tvPolicyText
        guard new != old.trimmingCharacters(in: .whitespacesAndNewlines) else { return nil }
        let type = ListingChangeBuilder.appInfoLocalizationType
        let blocked = new.isEmpty
            ? String(localized: "Apple requires this text from tvOS apps.", comment: "kind:error · Review & Push, an emptied Apple TV Privacy Policy")
            : nil
        return PendingChange(
            id: tvPolicyChangeID(remote.locale),
            appID: appID,
            section: .appInformation,
            group: group(.appPrivacy),
            title: "\(remote.locale.name) · \(Self.tvPolicyTitle)",
            flagRegion: remote.locale.regionCode,
            oldValue: Self.display(old),
            newValue: Self.display(new),
            source: source,
            blockedReason: blocked,
            requests: [Self.patch(type, id: remote.localizationID, attributes: [Self.tvPolicyAttribute: .text(new)])],
            restoreRequests: [Self.patch(type, id: remote.localizationID, attributes: [Self.tvPolicyAttribute: .text(old)])],
            conflictCheck: Self.attributeCheck(
                "/v1/\(type)/\(remote.localizationID)", key: Self.tvPolicyAttribute, expected: old.isEmpty ? nil : old
            )
        )
    }

    /// The queued text for `locale`, if one is queued.
    func queuedTVPolicy(_ locale: StoreLocale, in changes: [PendingChange]) -> String? {
        guard let change = Self.change(tvPolicyChangeID(locale), in: changes) else { return nil }
        return Self.document(of: change)?.attribute(Self.tvPolicyAttribute)?.stringValue ?? ""
    }
}
