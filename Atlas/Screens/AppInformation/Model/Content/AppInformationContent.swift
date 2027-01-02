//
//  AppInformationContent.swift
//  Atlas
//

import Foundation

/// App Information as App Store Connect has it, for one app and version:
/// what General, Age Rating, App Review and Export Compliance show before
/// pending changes are laid on top. Accessibility loads on its own
/// (`AccessibilityContent`).
struct AppInformationContent: Hashable, Sendable {
    var versions: [StorePageVersion]
    /// The version copyright, release, App Review and export compliance
    /// belong to; nil when the app has no version yet.
    var version: StorePageVersion?
    var ids: AppInformationResourceIDs
    var general: GeneralValues
    var ageRating: AgeRatingValues
    var review: AppReviewValues
    var export: ExportComplianceValues
    /// The state of the app info in `ids`, which decides whether categories
    /// can change; nil, in sample data, follows the version.
    var appInfoState: AppInfoState?

    /// The newest version that can still change.
    var editableVersion: StorePageVersion? { versions.first(where: \.isEditable) }

    /// Version-level values can change: the version isn't live or in review.
    var isVersionEditable: Bool { version?.isEditable ?? false }

    /// Copyright can change: at any time once a version is on its way, also
    /// while Apple has it. The version on the App Store is only read.
    var canEditCopyright: Bool {
        version.map { !$0.state.isLive && $0.state != .unknown } ?? false
    }

    /// The App Review details can change at any time, also on the App Store:
    /// App Review reads them for everything it's sent, with or without a
    /// version.
    var canEditReview: Bool { (ids.reviewVersion ?? version) != nil }

    /// Categories can change: they're the app info's.
    var canEditCategories: Bool {
        appInfoState?.isEditable ?? (version == nil || isVersionEditable)
    }

    /// Content rights are the app's, and change only with a version that can.
    var canEditContentRights: Bool { version == nil || isVersionEditable }

    /// Whether Apple lets a General or App Review field change now.
    func canEdit(_ field: AppInformationSuggestionField) -> Bool {
        switch field {
        case .primaryCategory, .secondaryCategory, .gamesSubcategories, .secondaryGamesSubcategories: canEditCategories
        case .contentRights: canEditContentRights
        case .release: isVersionEditable
        case .copyright: canEditCopyright
        case .contactFirstName, .contactLastName, .contactPhone, .contactEmail, .demoAccountRequired, .demoAccountName, .notes: canEditReview
        case .streamlinedPurchasing, .accessibilityURL: true
        }
    }
}
