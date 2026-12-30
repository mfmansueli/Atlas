//
//  SamplePushHistory.swift
//  Atlas
//

import Foundation

/// The two pushes Lumen Journal's Activity starts with: older texts in
/// eight languages, and three prices. Each can be put back, as in any app.
enum SamplePushHistory {
    private typealias Content = SampleStorePageContent

    static var records: [PushRecord] {
        [
            record(on: SampleStage.date(written(month: 10, day: 12, hour: 14, minute: 32), writtenOn: SampleStage.boardDay), pushed: texts),
            record(on: SampleStage.date(written(month: 7, day: 14, hour: 17, minute: 5), writtenOn: SampleStage.boardDay), pushed: prices),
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
        (.korean, "매일 쓰는 일기"),
        (.italian, "Il diario di ogni giorno"),
        (.spanishSpain, "Tu diario de cada día"),
        (.dutch, "Je dagboek voor elke dag"),
        (.swedish, "Din dagbok för varje dag"),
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

    // MARK: - Prices

    private static var prices: [PendingChange] {
        [
            price("Mexico", alpha2: "MX", alpha3: "MEX", old: "MX$ 549.00", new: "MX$ 439.00", delta: -20),
            price("Türkiye", alpha2: "TR", alpha3: "TUR", old: "₺1.299,99", new: "₺499,99", delta: -62),
            price("India", alpha2: "IN", alpha3: "IND", old: "₹2,499", new: "₹999", delta: -60),
        ]
    }

    private static func price(_ territory: String, alpha2: String, alpha3: String, old: String, new: String, delta: Int) -> PendingChange {
        let product = SamplePricingCatalog.lumenAnnualID
        func request(_ point: String) -> PushRequest {
            (try? PushRequest.json(.post, "/v1/subscriptionPrices", SubscriptionPriceCreateRequest(
                subscriptionID: product, territoryID: alpha3, pricePointID: "\(alpha3)-\(point)", preserveCurrentPrice: true
            ))) ?? PushRequest(method: .post, path: "/v1/subscriptionPrices")
        }
        return PendingChange(
            id: PriceChangeFactory.changeID(productID: product, territoryID: alpha3), appID: SampleApps.AppID.lumen, section: .subscriptionPricing,
            group: String(localized: "Subscription Pricing · \("Lumen Plus Annual")"), groupID: product, title: territory, flagRegion: alpha2,
            oldValue: old, newValue: new, deltaPercent: delta, source: .suggestion, requests: [request("new")], restoreRequests: [request("old")]
        )
    }

    private static func written(month: Int, day: Int, hour: Int, minute: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)) ?? .now
    }
}
