//
//  GrowPlanArea.swift
//  Atlas
//

import Foundation

/// Where a grow plan's step is done: a section of Atlas, the version on
/// its way to App Review, or the app's own code (Change the App…).
enum GrowPlanArea: String, CaseIterable, Codable, Hashable, Sendable {
    case storePage
    case screenshots
    case productPages
    case inAppEvents
    case appInformation
    case pricing
    case reviews
    case release
    /// A change in the app's own code, made by Claude Code on a branch.
    case app

    /// The section that opens for it; nil for the app's code.
    var section: AppWorkspaceSection? {
        switch self {
        case .storePage: .storePage
        case .screenshots: .screenshots
        case .productPages: .productPages
        case .inAppEvents: .inAppEvents
        case .appInformation: .appInformation
        case .pricing: .subscriptionPricing
        case .reviews: .reviews
        case .release: .overview
        case .app: nil
        }
    }

    /// The codes `propose_plan` takes.
    static var codes: String {
        allCases.map(\.rawValue).formatted(.list(type: .or))
    }
}
