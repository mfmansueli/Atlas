//
//  StoreVersionGeneralField.swift
//  Atlas
//

import Foundation

/// The fields of App Information's General page, by when Apple lets them
/// change (`StoreVersionContext.canEdit(_:)`).
enum StoreVersionGeneralField: Hashable, Sendable, CaseIterable {
    /// At any time.
    case copyright, primaryLanguage
    /// While the app info being prepared can change.
    case primaryCategory, secondaryCategory
    /// Only with a version that can change.
    case versionRelease, contentRights
}
