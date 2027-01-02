//
//  PageTestFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// A page with three languages, a build with two icons a test can show, and
/// tests at Apple, for the page test's suites. Everything is made up.
enum PageTestFixtures {
    static let app = StoreApp(id: "lumen", name: "Lumen Journal", bundleID: "app.lumen", primaryLocale: "en-US")
    static let today = Date(timeIntervalSince1970: 1_798_718_400)
    static let languages = ["en-US", "de-DE", "ja"]

    static let live = StorePageVersion(id: "live", listingVersion: ListingVersion("1.3", state: .readyForDistribution), platform: "IOS")
    static let next = StorePageVersion(id: "next", listingVersion: ListingVersion("1.4", state: .prepareForSubmission), platform: "IOS")

    static func snapshot(_ test: PageTestAtApple? = nil, live: StorePageVersion? = live, next: StorePageVersion? = next) -> PageTestSnapshot {
        PageTestSnapshot(
            liveVersion: live, nextVersion: next, buildNumber: "204", icons: [BuildIcon(name: "AppIcon-Warm"), BuildIcon(name: "AppIcon-Night")],
            languages: languages, pageSets: [set("page", screenshots: 5)], test: test
        )
    }

    static func set(_ id: String, screenshots: Int) -> LiveScreenshotSet {
        LiveScreenshotSet(id: id, locale: "en-US", displayType: .iPhone, screenshots: (1...screenshots).map {
            LiveScreenshot(id: "\(id)-\($0)", fileName: "\($0).png")
        })
    }

    // MARK: - On this Mac

    static func file(_ name: String = "1.png") -> ProductPageScreenshotsPush.File {
        ProductPageScreenshotsPush.File(path: "/tmp/page-test/\(name)", fileName: name, fileSize: 120, checksum: "")
    }

    static func screenshots(_ locale: String? = nil, on display: ScreenshotDisplayType = .iPhone, files: [String] = ["1.png"]) -> PageTestSet {
        PageTestSet(locale: locale, displayType: display, media: .screenshots, files: files.map(file))
    }

    /// Version A with new screenshots, Version B with new screenshots and
    /// an icon.
    static func draft(icon: String = "AppIcon-Warm") -> PageTestDraft {
        PageTestDraft(name: "Warm colors", versions: [
            PageTestVersionDraft(sets: [screenshots()]),
            PageTestVersionDraft(icon: PageTestIcon(name: icon), sets: [screenshots(files: ["2.png"])]),
        ])
    }

    // MARK: - At Apple

    /// “Warm colors”, started 11 days ago.
    static func running(state: String = "APPROVED") -> PageTestAtApple {
        PageTestAtApple(
            experiment: ProductPageExperiment(
                id: "exp-1", name: "Warm colors", platform: "IOS", state: state, trafficProportion: 50, reviewRequired: true,
                startDate: today.addingTimeInterval(-11 * 86400)
            ),
            versions: [version("tr-1", name: "Version A"), version("tr-2", name: "Version B", icon: "AppIcon-Warm")]
        )
    }

    /// Version B was put on the page `days` ago.
    static func used(daysAgo days: Double = 0) -> PageTestAtApple {
        var test = running(state: "COMPLETED")
        let date = today.addingTimeInterval(-days * 86400)
        test.experiment.endDate = date
        test.versions[1].treatment.promotedDate = date
        return test
    }

    private static func version(_ id: String, name: String, icon: String? = nil) -> PageTestVersionAtApple {
        PageTestVersionAtApple(
            treatment: ProductPageTreatment(id: id, name: name, iconName: icon),
            languages: languages.map { ProductPageTreatmentLocalization(id: "\(id)-\($0)", locale: $0) },
            screenshotSets: [set(id, screenshots: 5)]
        )
    }
}
