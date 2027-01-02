//
//  SamplePageTestServices.swift
//  Atlas
//

import Foundation

/// `PageTestServices` for the Sample App and DEBUG scenes: Lumen's page,
/// the icons of its build and a made-up test, on this Mac only.
@MainActor
struct SamplePageTestServices: PageTestServices {
    let store: SamplePageTestAppStore
    let drafts: PageTestDraftStore
    let files: ProductPageFilesFolder
    var buildNumber = SampleFacts.liveBuildNumber
    var icons = SamplePageTestData.icons
    /// Runs before each answer: a scene holds it, or has it fail.
    var beforeAnswering: @Sendable () async throws -> Void = {}
    /// Lumen's versions, which the sample's own release moves on.
    let versions: @MainActor (StoreApp) async throws -> [StorePageVersion]

    /// In the sample's folder, or in memory.
    init(
        store: SamplePageTestAppStore? = nil, folder: SampleFolder = SampleFolder(root: nil),
        versions: @escaping @MainActor (StoreApp) async throws -> [StorePageVersion] = { _ in
            [SampleStorePageContent.editableVersion, SampleStorePageContent.liveVersion]
        }
    ) {
        self.store = store ?? SamplePageTestAppStore(folder: folder.url("PageTest"))
        drafts = PageTestDraftStore(folder: folder.url("PageTest/Drafts"))
        files = folder.url("PageTest/Files").map(ProductPageFilesFolder.init(root:)) ?? .pageTests
        self.versions = versions
    }

    var requests: any PageTestRequesting { store }
    var transport: any PushTransport { store }
    var today: Date { SamplePageTestData.today }

    func snapshot(for app: StoreApp) async throws -> PageTestSnapshot {
        try await beforeAnswering()
        let pair = try await StorePages.pair(on: StorePageVersion.iOSPlatform, in: versions(app))
        let test = store.test
        // The page shows the version that was used.
        let used = test?.usedVersion?.screenshotSets ?? []
        return PageTestSnapshot(
            liveVersion: pair.live, nextVersion: pair.next, buildNumber: buildNumber, icons: icons, languages: SamplePageTestData.languages,
            pageSets: used.isEmpty ? SamplePageTestData.pageSets : used, test: test
        )
    }

    func icon(named name: String, template _: String?, side _: Int) -> AppIcon? { SamplePageTestData.picture(of: name) }
}
