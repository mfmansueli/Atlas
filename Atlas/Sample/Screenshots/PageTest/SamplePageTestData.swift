//
//  SamplePageTestData.swift
//  Atlas
//

import Foundation

/// Lumen Journal's made-up page test: “Warm colors” with two versions,
/// running for 12 days. Its versions show the page's screenshots in another
/// order; Version B also has a warmer icon.
enum SamplePageTestData {
    static let testID = "sample-page-test"
    static let warmIcon = "AppIcon-Warm"
    static let nightIcon = "AppIcon-Night"

    /// The day the boards show the test on; the Sample App's own day while
    /// it's open.
    static let boardDay = Calendar.gmtGregorian.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 12)) ?? .distantPast

    static var today: Date { SampleStage.today ?? boardDay }

    /// The icons of Lumen's build a test can show.
    static let icons = [BuildIcon(name: warmIcon, urlTemplate: nil), BuildIcon(name: nightIcon, urlTemplate: nil)]

    /// How an icon of the build is drawn; nil for one Lumen doesn't have.
    static func picture(of icon: String) -> AppIcon? {
        switch icon {
        case warmIcon: .symbol("moon.fill", top: 0xFFB65E, bottom: 0xE0602A)
        case nightIcon: .symbol("moon.fill", top: 0x4A4F77, bottom: 0x14152B)
        default: nil
        }
    }

    static var languages: [String] { ScreenshotsSampleData.scope }

    /// The page's iPhone screenshots in English, as Screenshots shows them.
    static var pageSets: [LiveScreenshotSet] {
        ScreenshotsSampleDocuments.live.screenshotSets.filter { $0.locale == ScreenshotsSampleData.primary && $0.displayType == .iPhone }
    }

    /// The page's set with its screenshots in `order`.
    static func sets(_ version: String, order: [Int]) -> [LiveScreenshotSet] {
        pageSets.map { set in
            var set = set
            set.id = "sample-\(version)-\(set.id)"
            set.screenshots = order.compactMap { set.screenshot(slot: $0) }
            return set
        }
    }

    /// The running test; `appPreviews` gives Version B one too.
    static func running(appPreviews: Bool = false) -> PageTestAtApple {
        PageTestAtApple(
            experiment: ProductPageExperiment(
                id: testID, name: "Warm colors", platform: StorePageVersion.iOSPlatform, state: "APPROVED", trafficProportion: 50, reviewRequired: true,
                startDate: today.addingTimeInterval(-11 * 86400)
            ),
            versions: [
                version("a", name: PageTestDraft.title(at: 0), order: [1, 0, 2, 3, 4]),
                version("b", name: PageTestDraft.title(at: 1), order: [2, 1, 0, 3, 4], icon: warmIcon, appPreviews: appPreviews),
            ]
        )
    }

    private static func version(_ id: String, name: String, order: [Int], icon: String? = nil, appPreviews: Bool = false) -> PageTestVersionAtApple {
        PageTestVersionAtApple(
            treatment: ProductPageTreatment(id: "sample-version-\(id)", name: name, iconName: icon),
            languages: languages.map { ProductPageTreatmentLocalization(id: "sample-version-\(id)-\($0)", locale: $0) },
            screenshotSets: sets(id, order: order),
            previewSets: appPreviews ? ScreenshotsSampleDocuments.live.previewSets.filter { $0.locale == ScreenshotsSampleData.primary } : []
        )
    }
}
