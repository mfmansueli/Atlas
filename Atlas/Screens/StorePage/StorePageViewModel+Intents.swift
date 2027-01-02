//
//  StorePageViewModel+Intents.swift
//  Atlas
//

import Foundation

// What menus, the overview and other sections ask the Store Page to do.
extension StorePageViewModel {
    /// The intents this section takes; the rest belong to other sections.
    static func handles(_ intent: WorkspaceIntent) -> Bool {
        switch intent {
        case .translateMissing, .findAndReplace, .importTranslations, .newVersion, .editNextVersion, .search, .showLanguage, .showInAppTexts: true
        case let .reviewFieldSuggestions(area), let .askForSuggestions(area): area == .storePage
        case .reviewSuggestions, .applyRecommendedPrices, .showResults, .editPriceSchedule, .showPrices, .openAppInformationPage,
             .reviewPageSuggestions, .showScreenshots, .showScreenshotsLanguage, .showPageTest, .showTerritoryPrice, .showRetention, .newRetentionMessage,
             .replyToAllReviews, .showPromoted, .showInAppEvents, .showInAppEventDates, .showProductPage, .makePageScreenshots, .pageAction, .autopilot: false
        }
    }

    /// Handles an intent now, or once the store page has loaded.
    func handle(_ intent: WorkspaceIntent) {
        pendingIntent = intent
        if isLoaded { performPendingIntent() }
    }

    func performPendingIntent() {
        guard let intent = pendingIntent else { return }
        pendingIntent = nil
        switch intent {
        case .translateMissing: presentTranslate()
        case .findAndReplace, .search: presentFindReplace()
        case .importTranslations:
            tab = .next
            isImporterPresented = true
        case .newVersion where canCreateVersion: openNewVersion()
        case .newVersion: break
        case .editNextVersion: startNextVersion()
        case .reviewFieldSuggestions: openSuggestions()
        case .askForSuggestions:
            // They're for the next version, whichever tab showed.
            openSuggestions()
            if tracksSuggestions { requestsAsk = true } else { sayWhyLocked() }
        case let .showLanguage(code):
            if let locale = nextListing?.locales.first(where: { $0.code == code }) { openEditor(locale) }
        case .showInAppTexts: mode = .inAppTexts
        case .reviewSuggestions, .applyRecommendedPrices, .showResults, .editPriceSchedule, .showPrices, .openAppInformationPage,
             .reviewPageSuggestions, .showScreenshots, .showScreenshotsLanguage, .showPageTest, .showTerritoryPrice, .showRetention, .newRetentionMessage,
             .replyToAllReviews, .showPromoted, .showInAppEvents, .showInAppEventDates, .showProductPage, .makePageScreenshots, .pageAction, .autopilot: break
        }
    }
}
