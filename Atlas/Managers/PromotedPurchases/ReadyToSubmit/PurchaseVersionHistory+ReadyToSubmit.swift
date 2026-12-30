//
//  PurchaseVersionHistory+ReadyToSubmit.swift
//  Atlas
//

import Foundation

/// Whether a purchase's next version is ready for App Review. The one place
/// that decides it: Pricing → Promoted's rows and the Submit sheet's both
/// ask here, so they never say different things about a picture.
extension PurchaseVersionHistory {
    /// Where the next version stands, counting what this Mac replaced:
    /// Apple goes on calling a version rejected until it's sent again, so
    /// one whose new picture was uploaded since is ready
    /// (`replacedPictureIDs`, from `PromotedPictureLedger`).
    func nextStage(replacedPictureIDs: Set<String>) -> PurchaseVersionStage? {
        guard let next else { return nil }
        guard next.stage == .rejected, let newPicture, replacedPictureIDs.contains(newPicture.id) else { return next.stage }
        return .readyToSubmit
    }

    /// Where the next version's new picture stands; nil without one.
    func newPictureStage(replacedPictureIDs: Set<String>) -> PurchaseVersionStage? {
        newPicture == nil ? nil : nextStage(replacedPictureIDs: replacedPictureIDs)
    }

    /// The next version has texts App Review hasn't seen; a language taken
    /// out counts too.
    var hasNewTexts: Bool {
        guard let next else { return false }
        return next.texts != live?.texts ?? [:]
    }
}
