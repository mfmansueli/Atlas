//
//  ScreenshotsViewModel+LanguageStrip.swift
//  Atlas
//

import Foundation

// Screenshots' language strip (board 93A): each language's counts, and the
// card open, which is All Languages or the language in view.
extension ScreenshotsViewModel {
    /// The page's languages, in order, with the captions suggested in each
    /// and what waits for a push on the device in view. While Apple has the
    /// version the cards say what it was sent, not what waits: the bar over
    /// the page counts that (`waitingShotCount`).
    var stripLanguages: [ScreenshotsStripLanguage] {
        let counts = Dictionary(grouping: proposedCaptions, by: \.locale).mapValues(\.count)
        let primary = context.primaryLocale.code
        return pageLocales.map { locale in
            let items = handPageItems(locale: locale.code, displayType: displayType)
            return ScreenshotsStripLanguage(
                locale: locale,
                suggested: counts[locale.code] ?? 0,
                notPushed: showsSentShots ? 0 : items.count { $0.cell.state.isPending },
                usesPrimary: locale.code != primary && (showsSentShots ? !hasSentShots(items) : items.isEmpty),
                place: shotsPlace
            )
        }
    }

    var stripItems: [PageCardItem<ScreenshotsStripCard>] {
        ScreenshotsStripCards.items(languages: stripLanguages, primaryName: context.primaryLocale.name)
    }

    /// The strip's open card. Opening a language leaves All Languages.
    var stripSelection: ScreenshotsStripCard {
        get { pageShowsAll ? .allLanguages : .language(currentPageLocale) }
        set {
            var state = viewState
            switch newValue {
            case .allLanguages:
                state.showsAllLanguages = true
            case let .language(locale):
                state.locale = locale
                state.showsAllLanguages = false
            }
            viewState = state
        }
    }
}
