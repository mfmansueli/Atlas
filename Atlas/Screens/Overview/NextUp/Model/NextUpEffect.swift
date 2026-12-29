//
//  NextUpEffect.swift
//  Atlas
//

import Foundation

/// What an item's one action does: open the exact place where it's
/// decided, or do the grouped decision at once (board 97). The Overview's
/// `OverviewPerformer` carries it out; the menu bar opens the place.
enum NextUpEffect: Hashable, Sendable {
    /// A section, on the page, language or question that settles it.
    case open(AppWorkspaceSection, WorkspaceIntent?)
    /// The Submit sheet, which asks for the build and the encryption answer.
    case submitSheet
    /// Review & Push, on the app's changes.
    case reviewPush
    /// Accept All: these open suggestions go to Review & Push (level 1,
    /// the toast offers Undo).
    case acceptSuggestions([FieldSuggestion.ID])
    /// Copy English to All: the primary language's `field` into each of
    /// `locales`, queued in Review & Push (level 1, Undo).
    case copyPrimaryField(ListingField, locales: [String])
    /// Fix All: What’s New says `new` instead of `old` in each of
    /// `locales`, queued in Review & Push (level 1, Undo).
    case fixWhatsNewVersion(old: String, new: String, locales: [String], riskID: ReviewRisk.ID)
    /// Change the App…: the sheet that asks the assistant for the code.
    case changeApp(finding: AnalyticsFinding.ID)
    /// An Analytics finding's place to act, as its own card does; the
    /// title goes in the bar that leads back to Analytics.
    case finding(FindingAction, title: String)

    /// Where the menu bar's line opens Atlas: the place, never the grouped
    /// decision itself.
    func destination(appID: StoreApp.ID) -> BackgroundDestination {
        switch self {
        case let .open(section, _): .section(section, appID: appID)
        case .submitSheet: .version(appID: appID)
        case .reviewPush: .reviewPush
        case .acceptSuggestions, .copyPrimaryField, .fixWhatsNewVersion, .changeApp: .section(.overview, appID: appID)
        case let .finding(action, _): .section(Self.section(of: action), appID: appID)
        }
    }

    /// The section a finding's action opens.
    static func section(of action: FindingAction) -> AppWorkspaceSection {
        if action.isInsideAnalytics { return .analytics }
        return switch action.area {
        case .storePage, .inAppTexts: .storePage
        case .screenshots: .screenshots
        case .pricing, .retention, .billing: .subscriptionPricing
        case .productPages: .productPages
        default: .analytics
        }
    }
}
