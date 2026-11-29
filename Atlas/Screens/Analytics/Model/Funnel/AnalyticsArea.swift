//
//  AnalyticsArea.swift
//  Atlas
//

import Foundation

/// The part of Atlas a finding or a change belongs to.
enum AnalyticsArea: String, Hashable, Sendable, Codable, CaseIterable {
    case storePage
    case screenshots
    case pricing
    case retention
    /// The paywall's text, in Store Page → In-App Texts.
    case inAppTexts
    case productPages
    /// Crashes, in Analytics → Stability.
    case stability
    /// Billing Grace Period, in Analytics → Billing and Plans.
    case billing
    /// A change in the app's own code, made in its project rather than in
    /// Atlas (onboarding that never shows Premium, a paywall's layout).
    case app

    var title: String {
        switch self {
        case .storePage: String(localized: "Store Page")
        case .screenshots: String(localized: "Screenshots")
        case .pricing: String(localized: "Pricing")
        case .retention: String(localized: "Retention")
        case .inAppTexts: String(localized: "In-App Texts")
        case .productPages: String(localized: "Custom Product Pages")
        case .stability: String(localized: "Stability")
        case .billing: String(localized: "Billing")
        case .app: String(localized: "App’s Code", comment: "kind:pill · a finding whose fix is in the app's project")
        }
    }

    /// Where its fix is made; the app's code stays in Analytics.
    var section: AppWorkspaceSection {
        switch self {
        case .storePage, .inAppTexts: .storePage
        case .screenshots: .screenshots
        case .pricing, .retention: .subscriptionPricing
        case .productPages: .productPages
        case .stability, .billing, .app: .analytics
        }
    }
}
