//
//  PurchaseVersion.swift
//  Atlas
//

import Foundation

/// A numbered copy of a purchase's picture and texts, the thing App Review
/// reads (`subscriptionVersions`, `inAppPurchaseVersions`).
struct PurchaseVersion: Identifiable, Hashable, Sendable {
    /// What the App Store shows in one language.
    struct Text: Hashable, Sendable {
        var name: String
        var detail: String
    }

    var id: String
    /// 1, 2, … in the order they were made.
    var number: Int
    /// As App Store Connect names it, `PREPARE_FOR_SUBMISSION`.
    var state: String?
    /// Every picture it has; Apple shows the first that worked.
    var pictures: [PurchasePicture] = []
    /// By language code.
    var texts: [String: Text] = [:]

    var stage: PurchaseVersionStage { PurchaseVersionStage(state: state) }

    var picture: PurchasePicture? {
        pictures.first { !$0.hasFailed && !$0.isUnfinished }
    }

    /// The text for `locale`, else in English, else the first.
    func text(preferring locale: String) -> Text? {
        texts[locale] ?? texts["en-US"] ?? texts.sorted { $0.key < $1.key }.first?.value
    }
}
