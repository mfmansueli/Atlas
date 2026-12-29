//
//  RejectionFixPlace.swift
//  Atlas
//

import Foundation

/// Where a fix for a rejection is made, as `report_rejection_fixes` names
/// it. Atlas only opens the place: what's sent is the person's to decide.
enum RejectionFixPlace: String, CaseIterable, Codable, Hashable, Sendable {
    /// Sign-in, demo account, contact and notes for App Review.
    case reviewInformation
    /// The answer to App Review, on Apple's site.
    case reply
    case storePage
    case screenshots
    case ageRating
    case appPrivacy
    case appCompliance
    case subscriptions
    case inAppEvents
    /// The app's own code: a new build.
    case app

    static var codes: String { allCases.map(\.rawValue).joined(separator: ", ") }

    var systemImage: String {
        switch self {
        case .reviewInformation: "person.crop.circle"
        case .reply: "text.bubble"
        case .storePage: "doc.text"
        case .screenshots: "photo.on.rectangle"
        case .ageRating: "questionmark.circle"
        case .appPrivacy: "hand.raised"
        case .appCompliance: "checkmark.shield"
        case .subscriptions: "tag"
        case .inAppEvents: "calendar"
        case .app: "hammer"
        }
    }

    /// Nil when it's done in App Store Connect.
    var destination: SubmissionBlocker.Destination? {
        switch self {
        case .reviewInformation: .section(.appInformation, .openAppInformationPage(.appReview))
        case .reply: nil
        case .storePage: .section(.storePage, nil)
        case .screenshots: .section(.screenshots, nil)
        case .ageRating: .section(.appInformation, .openAppInformationPage(.ageRating))
        case .appPrivacy: .section(.appInformation, .openAppInformationPage(.appPrivacy))
        case .appCompliance: .section(.appInformation, .openAppInformationPage(.appCompliance))
        case .subscriptions: .section(.subscriptionPricing, nil)
        case .inAppEvents: .section(.inAppEvents, nil)
        // The new build is chosen where the version is submitted.
        case .app: .submitSheet
        }
    }
}
