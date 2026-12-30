//
//  ListingVersion+Lock.swift
//  Atlas
//

import Foundation

extension ListingVersion {
    /// Why the version's texts and screenshots can't change now, and what
    /// the person can do about it; nil when they can. The same words for the
    /// person's menus and an assistant's refusal.
    var lockReason: String? {
        switch StoreVersionStage(state: state) {
        case .writing, .rejected: nil
        case .waitingForApple, .inReview:
            withAppleReason
        case .approvedWaitingForPerson:
            String(
                localized: "Apple approved \(versionString). Release it first; changes go in the version after it.",
                comment: "kind:error · why the next version's texts and screenshots can't change"
            )
        case .approvedWaitingForApple:
            String(
                localized: "Apple approved \(versionString). Changes go in the version after it, once it’s out.",
                comment: "kind:error · why the next version's texts and screenshots can't change"
            )
        case .notStarted:
            String(
                localized: "\(versionString) is on the App Store, where only its Promotional Text changes.",
                comment: "kind:error · why another text of the version on the App Store can't change"
            )
        }
    }

    /// Submitted: the API takes a submission back only while it waits for
    /// review or is in review.
    private var withAppleReason: String {
        if SampleStage.isOpen { return SampleText.locked(versionString) }
        guard state.isWithAppReview else {
            return String(
                localized: "Apple has version \(versionString). It can change once Apple is done with it.",
                comment: "kind:error · why the next version's texts and screenshots can't change"
            )
        }
        return String(
            localized: "Apple has version \(versionString). To change it, cancel the submission first.",
            comment: "kind:error · why the next version's texts and screenshots can't change"
        )
    }
}
