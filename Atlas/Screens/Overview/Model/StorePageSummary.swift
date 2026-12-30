//
//  StorePageSummary.swift
//  Atlas
//

import Foundation

/// What the overview's Store page card, its header line and the sidebar's
/// coverage ring show for one app. Produced by `StorePageServices`.
struct StorePageSummary: Hashable, Sendable {
    /// The version the Store Page edits, e.g. "1.4"; nil when the app has none.
    var versionString: String?
    /// App Store Connect's state for it, e.g. "Prepare for Submission".
    var versionState: String?
    /// Whether that version can still be edited (not live or in review).
    var hasEditableVersion: Bool
    /// Every version App Store Connect listed, for the versions every page
    /// shows (`StoreVersionStore`); empty when a sample doesn't say.
    var versions: [StorePageVersion] = []
    /// The state of the app info being prepared, when the summary's version
    /// is on its way.
    var appInfoState: AppInfoState?
    /// Locales with a store page.
    var localeCount: Int
    /// Their App Store Connect codes, e.g. `en-US`, to compare with the
    /// languages the app's project supports.
    var localeCodes: [String] = []
    /// Every App Store locale.
    var totalLocaleCount: Int = StoreLocaleCatalog.all.count
    /// Filled fields ÷ all fields across the app's locales, 0…1.
    var completeness: Double
    var missingCount: Int
    var machineTranslatedCount: Int
    var overLimitCount: Int
}
