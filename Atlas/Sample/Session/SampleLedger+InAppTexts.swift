//
//  SampleLedger+InAppTexts.swift
//  Atlas
//

import Foundation

/// The subscriptions' and purchases' names, descriptions and review notes
/// pushed in the sample.
extension SampleLedger {
    func applying(to content: InAppTextsContent, appID: StoreApp.ID) -> InAppTextsContent {
        var content = content
        let notes = InAppReviewNoteChangeBuilder(appID: appID, content: content)
        for change in record.pushed {
            guard let productID = notes.productID(of: change) else { continue }
            content.reviewNotes[productID] = change.newValue.isEmpty ? nil : change.newValue
        }
        let builder = InAppTextChangeBuilder(appID: appID, content: content)
        let texts = record.pushed.filter(builder.owns).map { change in
            var change = change
            // Accepted before it was pushed: not a suggestion any more.
            change.source = .you
            return change
        }
        guard !texts.isEmpty else { return content }
        let written = texts.compactMap { change in
            change.requests.first?.body.flatMap { try? JSONDecoder().decode(StorePageWriteDocument.self, from: $0) }?.attribute("locale")
        }
        let locales = Set(content.locales).union(written.compactMap(StoreLocaleCatalog.locale(code:)))
        var matrix = content.matrix(primaryLocale: .englishUS, locales: Array(locales))
        builder.apply(texts, to: &matrix)
        for locale in matrix.locales {
            for column in matrix.columns {
                let value = matrix.value(column, in: locale)
                if !value.isEmpty || content.texts[locale]?[column.id] != nil { content.texts[locale, default: [:]][column.id] = value }
            }
        }
        return content
    }
}
