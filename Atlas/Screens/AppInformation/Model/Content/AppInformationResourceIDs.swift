//
//  AppInformationResourceIDs.swift
//  Atlas
//

import Foundation

/// The App Store Connect resources App Information writes to.
struct AppInformationResourceIDs: Hashable, Sendable {
    /// The `apps` resource: content rights and the accessibility URL.
    var appID: StoreApp.ID
    /// The app info being prepared (else the live one): categories.
    var appInfoID: String
    /// Its `ageRatingDeclarations` resource.
    var ageRatingDeclarationID: String?
    /// The app info that declaration is read from, when it isn't
    /// `appInfoID`: the live one, while the next version is only on this
    /// Mac.
    var ageRatingAppInfoID: String?
    /// The shown version: copyright and release.
    var versionID: String?
    /// The version the App Review details are of, when it isn't the shown
    /// one: they can change at any time, so until the next version is
    /// started they're the one on the App Store's.
    var reviewVersion: StorePageVersion?
    /// That version's `appStoreReviewDetails`; nil until it has one.
    var reviewDetailID: String?
}
