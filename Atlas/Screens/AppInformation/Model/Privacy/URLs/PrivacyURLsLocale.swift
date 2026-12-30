//
//  PrivacyURLsLocale.swift
//  Atlas
//

import Foundation

/// One locale's privacy URLs, and the policy's text for Apple TV, as App
/// Store Connect has them on its
/// `appInfoLocalizations` resource.
struct PrivacyURLsLocale: Identifiable, Hashable, Sendable {
    var locale: StoreLocale
    var localizationID: String
    var policyURL = ""
    var choicesURL = ""
    /// "Apple TV Privacy Policy": the policy itself, only for tvOS apps.
    var tvPolicyText = ""

    var id: String { locale.code }
}
