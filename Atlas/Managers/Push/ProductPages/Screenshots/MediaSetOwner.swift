//
//  MediaSetOwner.swift
//  Atlas
//

import Foundation

/// Whose page a set of screenshots or App Previews is made on: a custom
/// product page's language, or a page test version's.
enum MediaSetOwner: String, Codable, Hashable, Sendable {
    case customProductPage
    case testVersion

    /// App Store Connect's resource for one language of it.
    var resourceType: String {
        switch self {
        case .customProductPage: "appCustomProductPageLocalizations"
        case .testVersion: "appStoreVersionExperimentTreatmentLocalizations"
        }
    }

    /// The set's relationship to it.
    var relationship: String {
        switch self {
        case .customProductPage: "appCustomProductPageLocalization"
        case .testVersion: "appStoreVersionExperimentTreatmentLocalization"
        }
    }
}
