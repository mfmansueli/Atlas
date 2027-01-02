//
//  SamplePushHistory.swift
//  Atlas
//

import Foundation

/// The pushes Lumen Journal's Activity starts with: older texts of 1.4 in
/// the page's languages, the screenshots Analytics' finding is about, and
/// three prices. Each text and price can be put back, as in any app.
@MainActor
enum SamplePushHistory {
    private typealias Content = SampleStorePageContent

    static var records: [PushRecord] {
        [
            // After 1.3 came out: these are 1.4's texts.
            record(on: SampleStage.date(written(month: 11, day: 8, hour: 14, minute: 32), writtenOn: SampleStage.boardDay), pushed: texts),
            screenshots,
            record(on: pricesDate, pushed: prices),
        ]
    }

    private static func record(on date: Date, pushed: [PendingChange]) -> PushRecord {
        PushRecord(date: date, appID: SampleApps.AppID.lumen, appName: SampleApps.lumen.name, title: PushRecord.title(for: pushed), pushed: pushed)
    }

    // MARK: - Texts

    /// Each language's subtitle before the one Lumen has now.
    private static let olderSubtitles: [(StoreLocale, String)] = [
        (.german, "Tagebuch für jeden Tag"),
        (.french, "Votre journal de tous les jours"),
        (.japanese, "毎日の日記"),
        (.italian, "Il diario di ogni giorno"),
        (.spanishSpain, "Tu diario de cada día"),
        (.spanishMexico, "Tu diario de todos los días"),
        (.portugueseBrazil, "Seu diário de todos os dias"),
        (.arabic, "يومياتك كل يوم"),
    ]

    private static var texts: [PendingChange] {
        let content = Content.lumen(versionID: Content.editableVersionID)
        let builder = ListingChangeBuilder(appID: SampleApps.AppID.lumen, ids: content.ids, versionString: content.version.versionString)
        return olderSubtitles.flatMap { locale, subtitle in
            let now = content.texts[locale] ?? [:]
            let keywords = now[.keywords] ?? ""
            let older: [(ListingField, String)] = [
                (.subtitle, subtitle),
                (.promotionalText, ""),
                (.keywords, keywords.split(separator: ",").dropLast().joined(separator: ",")),
            ]
            return older.map { field, old in
                change(builder, content: content, key: ListingFieldKey(locale, field), old: old, new: now[field] ?? "")
            }
        }
    }

    private static func change(
        _ builder: ListingChangeBuilder, content: StorePageContent, key: ListingFieldKey, old: String, new: String
    ) -> PendingChange {
        let level = key.field.level
        let id = content.ids.localizationID(for: key.locale, at: level) ?? key.id
        let type = level == .app ? ListingChangeBuilder.appInfoLocalizationType : ListingChangeBuilder.versionLocalizationType
        func request(_ value: String) -> PushRequest {
            ListingChangeBuilder.patch(path: "/v1/\(type)/\(id)", type: type, id: id, attributes: [key.field.rawValue: value.isEmpty ? nil : value])
        }
        return PendingChange(
            id: builder.changeID(for: key), appID: SampleApps.AppID.lumen, section: .storePage,
            group: String(localized: "Store Page · version \(content.version.versionString)", comment: "kind:section-title · Activity, what a push changed"), title: key.title, flagRegion: key.locale.regionCode,
            oldValue: old, newValue: new, source: .you, requests: [request(new)], restoreRequests: [request(old)]
        )
    }

    // MARK: - Screenshots

    /// The sets that are live, on the day Analytics' finding names.
    private static var screenshots: PushRecord {
        let data = ScreenshotsSampleData.self
        let locales = data.liveLocales
        let summary = ScreenshotPushSummary(
            pushedCount: locales.count * data.liveDisplays.count * data.slotNames.count, failures: [], locales: locales, keptLocales: [], isRestore: false
        )
        return PushRecord(
            date: data.liveDate, appID: SampleApps.AppID.lumen, appName: SampleApps.lumen.name, title: summary.title, pushed: [], screenshots: summary
        )
    }

    // MARK: - Prices

    private static var pricesDate: Date {
        SampleStage.date(written(month: 7, day: 14, hour: 17, minute: 5), writtenOn: SampleStage.boardDay)
    }

    /// From Apple's equalized price to today's, where Pricing has its own:
    /// Mexico, Türkiye and India.
    private static var prices: [PendingChange] {
        guard let product = SamplePricingCatalog.catalog(for: SampleApps.AppID.lumen).product(id: SamplePricingCatalog.lumenAnnualID) else { return [] }
        let sheet = SamplePriceSheets.sheet(for: product, commission: .smallBusiness, canReadSales: true)
        let factory = PriceChangeFactory(appID: SampleApps.AppID.lumen, product: product)
        return ["MEX", "TUR", "IND"].compactMap { id in
            guard let territory = TerritoryCatalog.standard.territory(alpha3: id), let price = sheet.prices[id] else { return nil }
            return factory.change(for: territory, from: price.equalized, to: price.current, source: .suggestion, at: pricesDate)
        }
    }

    private static func written(month: Int, day: Int, hour: Int, minute: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)) ?? .now
    }
}
