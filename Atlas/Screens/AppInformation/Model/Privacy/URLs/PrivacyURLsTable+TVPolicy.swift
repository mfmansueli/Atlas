//
//  PrivacyURLsTable+TVPolicy.swift
//  Atlas
//

import Foundation

/// The Apple TV Privacy Policy in the Privacy URLs table: the policy's text,
/// one per language, which Apple requires from an app with a tvOS version.
extension PrivacyURLsTable {
    /// App Store Connect's text, or the queued one.
    func tvPolicyText(_ locale: StoreLocale) -> String {
        queuedTVPolicies[locale] ?? content.remote(locale)?.tvPolicyText ?? ""
    }

    func isTVPolicyPending(_ locale: StoreLocale) -> Bool {
        queuedTVPolicies[locale] != nil
    }

    /// "Required", or nil.
    func tvPolicyProblem(_ locale: StoreLocale) -> String? {
        isTVPolicyMissing(locale) ? String(localized: "Required") : nil
    }

    private func isTVPolicyMissing(_ locale: StoreLocale) -> Bool {
        content.hasTVOS && tvPolicyText(locale).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Languages without the text; none for an app without tvOS.
    var missingTVPolicyLocales: [StoreLocale] {
        locales.filter(isTVPolicyMissing)
    }

    /// Languages with the text, of an app with tvOS.
    var tvPolicyCount: Int {
        content.hasTVOS ? locales.count - missingTVPolicyLocales.count : 0
    }

    /// The queue's change for the text of `locale` set to `value`, like
    /// `choicesChange`.
    func tvPolicyChange(_ locale: StoreLocale, to value: String) -> (id: String, change: PendingChange?) {
        let builder = choicesBuilder
        let id = builder.tvPolicyChangeID(locale)
        guard content.hasTVOS, let remote = content.remote(locale) else { return (id, nil) }
        return (id, builder.tvPolicyChange(for: remote, to: value))
    }
}
