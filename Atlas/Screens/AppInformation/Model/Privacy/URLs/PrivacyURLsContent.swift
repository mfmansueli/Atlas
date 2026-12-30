//
//  PrivacyURLsContent.swift
//  Atlas
//

import Foundation

/// The Privacy URLs tab's data from App Store Connect: the app info being
/// prepared (else the live one) and each locale's Privacy Policy URL, User
/// Privacy Choices URL and, for an app with a tvOS version, Apple TV
/// Privacy Policy.
struct PrivacyURLsContent: Hashable, Sendable {
    var appInfoID: String
    var primaryLocale: StoreLocale
    /// By English name, as App Store Connect lists them.
    var locales: [PrivacyURLsLocale]
    /// The app info's state: its URLs change only while it's being
    /// prepared. Nil, in sample data, reads as being prepared.
    var appInfoState: AppInfoState?
    /// The app has a tvOS version: Apple requires the policy's text too, as
    /// Apple TV has no browser to open its URL in.
    var hasTVOS = false

    init(
        appInfoID: String, primaryLocale: StoreLocale, locales: [PrivacyURLsLocale], appInfoState: AppInfoState? = nil, hasTVOS: Bool = false
    ) {
        self.appInfoState = appInfoState
        self.hasTVOS = hasTVOS
        self.appInfoID = appInfoID
        self.primaryLocale = primaryLocale
        self.locales = locales.sorted { $0.locale.name.localizedStandardCompare($1.locale.name) == .orderedAscending }
    }

    /// The URLs can change now.
    var isEditable: Bool { appInfoState?.isEditable ?? true }

    func remote(_ locale: StoreLocale) -> PrivacyURLsLocale? {
        locales.first { $0.locale == locale }
    }
}
