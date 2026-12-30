//
//  StorePageViewModel+AppleModel.swift
//  Atlas
//

import Foundation

extension StorePageViewModel: AppleShortTextsWriting {
    func appleShortTexts() -> [AppleShortTextRequest] {
        guard tracksSuggestions, let listing = nextListing, listing.canEdit(.promotionalText), let limit = ListingField.promotionalText.limit
        else { return [] }
        return listing.locales.compactMap { locale in
            let description = listing.value(.description, in: locale)
            guard !description.isEmpty else { return nil }
            return AppleShortTextRequest(
                localeCode: locale.code, languageName: locale.name, appName: listing.value(.name, in: locale),
                subtitle: listing.value(.subtitle, in: locale), description: description,
                current: listing.value(.promotionalText, in: locale), limit: limit.maximum
            )
        }
    }
}
