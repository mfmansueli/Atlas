//
//  ReviewDisplayText+Language.swift
//  Atlas
//

import Foundation

extension ReviewDisplayText {
    /// A text in `language`: translated when it's there and wanted, else as
    /// written; as is when it's the app's own language.
    init(title: String, body: String, language: String, translation: ReviewTranslation?, showsTranslation: Bool) {
        guard !ReviewLanguage.isAppLanguage(language) else {
            self.init(title: title, body: body, note: nil, toggleTitle: nil, isTranslated: false, isRightToLeft: false)
            return
        }
        let name = ReviewLanguage.name(of: language)
        if showsTranslation, let translation {
            self.init(
                title: translation.title, body: translation.body, note: String(localized: "Translated from \(name)"),
                toggleTitle: String(localized: "Show Original"), isTranslated: true, isRightToLeft: false
            )
        } else {
            self.init(
                title: title, body: body, note: String(localized: "Original, in \(name)"),
                toggleTitle: translation == nil ? nil : String(localized: "Show Translation"),
                isTranslated: false, isRightToLeft: ReviewLanguage.isRightToLeft(language)
            )
        }
    }
}
