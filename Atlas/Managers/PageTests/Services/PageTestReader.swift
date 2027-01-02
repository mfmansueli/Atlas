//
//  PageTestReader.swift
//  Atlas
//

import Foundation

/// Reads the app's iOS page, its build's icons and its page test from App
/// Store Connect.
struct PageTestReader: Sendable {
    let client: AppStoreConnectClient

    func snapshot(for app: StoreApp) async throws -> PageTestSnapshot {
        let client = client
        async let listed = client.appStoreVersions(appID: app.id)
        async let tests = client.productPageExperiments(appID: app.id)
        let versions = try await StorePageVersion.pickerVersions(
            from: listed.compactMap { StorePageContentLoader.version($0, isFirstVersion: false) }
        )
        let pair = StorePages.pair(on: StorePageVersion.iOSPlatform, in: versions)
        var snapshot = PageTestSnapshot(liveVersion: pair.live, nextVersion: pair.next)
        if let live = pair.live {
            async let build = icons(ofVersion: live.id)
            let localizations = try await client.appStoreVersionLocalizations(versionID: live.id)
            let codes = localizations.map(\.attributes.locale)
            snapshot.languages = Self.ordered(codes, first: app.primaryLocale)
            if let first = localizations.first(where: { $0.attributes.locale == snapshot.languages.first }) {
                snapshot.pageSets = try await client.liveScreenshotSets(localizationID: first.id, locale: first.attributes.locale)
            }
            (snapshot.buildNumber, snapshot.icons) = try await build
        }
        snapshot.test = try await test(among: tests, primaryLocale: snapshot.primaryLocale)
        return snapshot
    }

    /// The build on the App Store and the icons a test can take from it.
    private func icons(ofVersion versionID: String) async throws -> (number: String?, icons: [BuildIcon]) {
        guard let build = try await client.versionBuild(versionID: versionID) else { return (nil, []) }
        return try await (build.attributes.version, client.buildTestIcons(buildID: build.id))
    }

    /// The iOS test in the way of a new one, whoever made it, else the last
    /// one that ended, with its versions.
    private func test(among tests: [ProductPageExperiment], primaryLocale: String) async throws -> PageTestAtApple? {
        guard let experiment = Self.current(among: tests) else { return nil }
        let client = client
        let treatments = try await client.productPageTreatments(experimentID: experiment.id)
        let versions = try await ConcurrentReads.map(treatments) { treatment in
            try await Self.version(treatment, primaryLocale: primaryLocale, client: client)
        }
        return PageTestAtApple(experiment: experiment, versions: versions)
    }

    private static func version(
        _ treatment: ProductPageTreatment, primaryLocale: String, client: AppStoreConnectClient
    ) async throws -> PageTestVersionAtApple {
        let languages = try await client.productPageTreatmentLocalizations(treatmentID: treatment.id)
        var version = PageTestVersionAtApple(treatment: treatment, languages: languages)
        guard let shown = languages.first(where: { $0.locale == primaryLocale }) ?? languages.first else { return version }
        let page = "/v1/\(MediaSetOwner.testVersion.resourceType)/\(shown.id)"
        let locale = shown.locale ?? primaryLocale
        version.screenshotSets = try await client.liveScreenshotSets(path: "\(page)/appScreenshotSets", locale: locale)
        version.previewSets = try await client.livePreviewSets(path: "\(page)/appPreviewSets", locale: locale)
        return version
    }

    /// The test the page shows: one that isn't over, else the newest that
    /// is.
    static func current(among tests: [ProductPageExperiment]) -> ProductPageExperiment? {
        let platform = ProductPageExperimentRequests.platform
        let mine = tests.filter { ($0.platform ?? platform) == platform }
        return mine.first { !$0.isFinished } ?? mine.max { ($0.endDate ?? .distantPast) < ($1.endDate ?? .distantPast) }
    }

    /// The app's first language, then the others as App Store Connect lists
    /// them.
    static func ordered(_ codes: [String], first: String?) -> [String] {
        guard let first, codes.contains(first) else { return codes }
        return [first] + codes.filter { $0 != first }
    }
}
