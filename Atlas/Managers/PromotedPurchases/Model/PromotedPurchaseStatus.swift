//
//  PromotedPurchaseStatus.swift
//  Atlas
//

import Foundation

/// Where a promoted purchase stands, the one thing its row says (README-DS
/// §24). It comes from two states at Apple, the promotion's and its
/// picture's: a push only uploads the picture, and Apple looks at it when
/// that version of the purchase is submitted.
enum PromotedPurchaseStatus: Hashable, Sendable {
    /// Stop Promoting…, not pushed: it leaves with the push.
    case leaving
    /// Added, or its picture changed, and not pushed. `replacesPicture`:
    /// the one before it is on the App Store.
    case notPushed(replacesPicture: Bool)
    /// Apple said no to the picture. `keepsPicture`: the one before it is
    /// still on the App Store.
    case rejected(keepsPicture: Bool)
    /// Promoted without a picture, in App Store Connect.
    case needsPicture
    /// Everything but the app: it can't finish the purchase yet.
    case waitingForApp(pictureIsReady: Bool)
    /// The picture is up, and waits for the purchase to be submitted.
    case readyToSubmit(replacesPicture: Bool)
    case inReview(replacesPicture: Bool)
    /// The picture is approved and Apple doesn't call the promotion
    /// approved yet.
    case approved
    case onAppStore

    init(_ facts: PromotedPurchaseFacts) {
        self = Self.status(facts)
    }

    private static func status(_ facts: PromotedPurchaseFacts) -> PromotedPurchaseStatus {
        if facts.isQueuedToStop { return .leaving }
        guard let promotion = facts.promotion else { return .notPushed(replacesPicture: false) }
        let history = facts.history
        let hasLivePicture = history.livePicture != nil
        let isLive = hasLivePicture && (promotion.review == .approved || promotion.review == nil)
        if facts.hasQueuedPicture { return .notPushed(replacesPicture: isLive) }
        let stage = history.newPictureStage(replacedPictureIDs: facts.replacedPictureIDs)
        if stage == .rejected || (stage == nil && promotion.review == .rejected) {
            return .rejected(keepsPicture: stage == .rejected && isLive)
        }
        if stage == nil, !hasLivePicture {
            // No picture Atlas can read: Apple's word on the promotion.
            switch promotion.review {
            case .approved: return facts.isAppMissingCode ? .waitingForApp(pictureIsReady: false) : .onAppStore
            case .inReview: return facts.isAppMissingCode ? .waitingForApp(pictureIsReady: false) : .inReview(replacesPicture: false)
            default: return .needsPicture
            }
        }
        if facts.isAppMissingCode { return .waitingForApp(pictureIsReady: stage == .readyToSubmit) }
        switch stage {
        case .readyToSubmit: return .readyToSubmit(replacesPicture: isLive)
        case .inReview: return .inReview(replacesPicture: isLive)
        default: break
        }
        switch promotion.review {
        case .approved, nil: return .onAppStore
        case .inReview: return .inReview(replacesPicture: false)
        default: return .approved
        }
    }

    /// Whether people can buy it on the App Store now.
    var isLive: Bool {
        switch self {
        case .onAppStore, .notPushed(replacesPicture: true), .rejected(keepsPicture: true), .readyToSubmit(replacesPicture: true),
             .inReview(replacesPicture: true): true
        default: false
        }
    }
}
