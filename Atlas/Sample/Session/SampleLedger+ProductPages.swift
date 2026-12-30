//
//  SampleLedger+ProductPages.swift
//  Atlas
//

import Foundation

/// The custom product pages made and changed in the sample.
extension SampleLedger {
    func applying(to snapshot: ProductPagesSnapshot, appID: StoreApp.ID) -> ProductPagesSnapshot {
        let builder = ProductPageChangeBuilder(appID: appID)
        let changes = record.pushed.filter(builder.owns)
        guard !changes.isEmpty else { return snapshot }
        var snapshot = snapshot
        for change in changes where builder.isNewPage(change) {
            guard let page = Self.page(createdBy: change), !snapshot.pages.contains(where: { $0.id == page.id }) else { continue }
            snapshot.pages.append(page)
        }
        snapshot.pages = snapshot.pages.compactMap { page in
            let edits = builder.edits(for: page.id, in: changes)
            return edits.isDeleted ? nil : Self.page(page, with: edits)
        }
        return snapshot
    }

    private static func page(_ page: ProductPage, with edits: ProductPageEdits) -> ProductPage {
        guard !edits.isEmpty else { return page }
        var page = page
        page.name = edits.name ?? page.name
        page.isVisible = edits.isVisible ?? page.isVisible
        let writesVersion = edits.deepLink != nil || !edits.texts.isEmpty || !edits.keywords.isEmpty || !edits.screenshots.isEmpty
            || !edits.appPreviews.isEmpty
        guard writesVersion, var version = page.editing else { return page }
        if version.state.isApproved {
            // An approved version keeps its texts: the push made the next one.
            version.id += "-next"
            version.number += 1
            version.state = .prepareForSubmission
        }
        version.deepLink = edits.deepLink ?? version.deepLink
        let locales = Set(edits.texts.keys).union(edits.keywords.keys).union(edits.screenshots.keys).union(edits.appPreviews.keys)
        for locale in locales.sorted() {
            var localization = version.localization(locale) ?? ProductPageLocalization(id: "\(version.id).\(locale)", locale: locale)
            localization.promotionalText = edits.texts[locale] ?? localization.promotionalText
            localization.keywords = edits.keywords[locale] ?? localization.keywords
            if let sets = edits.screenshots[locale] {
                localization.screenshotDisplayTypes = types(localization.screenshotDisplayTypes, adding: sets)
            }
            if let sets = edits.appPreviews[locale] { localization.previewTypes = types(localization.previewTypes, adding: sets) }
            version.localizations.removeAll { $0.locale == locale }
            version.localizations.append(localization)
        }
        page.versions.removeAll { $0.id == version.id }
        page.versions.append(version)
        return page
    }

    private static func types(_ types: [String], adding sets: [ScreenshotDisplayType: [ProductPageScreenshotsPush.File]]) -> [String] {
        let written = sets.filter { !$0.value.isEmpty }.map(\.key.rawValue)
        let emptied = sets.filter(\.value.isEmpty).map(\.key.rawValue)
        return Array(Set(types).union(written).subtracting(emptied)).sorted()
    }

    /// The page a "Create “Private diary”" change made, from its request.
    private static func page(createdBy change: PendingChange) -> ProductPage? {
        guard let object = change.requests.first?.body.flatMap({ try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }),
              let name = ((object["data"] as? [String: Any])?["attributes"] as? [String: Any])?["name"] as? String,
              let included = object["included"] as? [[String: Any]] else { return nil }
        let id = pageID(of: change)
        let attributes = { (item: [String: Any]) in item["attributes"] as? [String: Any] ?? [:] }
        let link = included.first { $0["type"] as? String == ProductPageLocaleWrite.versionType }.map(attributes)?["deepLink"] as? String
        let localizations = included.filter { $0["type"] as? String == ProductPageLocaleWrite.localizationType }.compactMap { item in
            (attributes(item)["locale"] as? String).map { locale in
                ProductPageLocalization(
                    id: "\(id).\(locale)", locale: locale, promotionalText: attributes(item)["promotionalText"] as? String ?? "",
                    keywords: keywords(locale: locale, in: change)
                )
            }
        }
        let version = ProductPageVersion(
            id: "\(id)-v1", number: 1, state: .prepareForSubmission, deepLink: link ?? "", localizations: localizations
        )
        return ProductPage(id: id, name: name, url: SampleProductPagesData.link(id), isVisible: false, versions: [version])
    }

    static func pageID(of change: PendingChange) -> ProductPage.ID { "sample-\(change.groupID ?? change.id)" }

    private static func keywords(locale: String, in change: PendingChange) -> [String] {
        let value = change.creation?.fields.first { $0.id == "page.\(locale).keywords" }?.newValue
        return value.map(ProductPageChangeBuilder.keywords(in:)) ?? []
    }
}
