//
//  FakePageTestServices.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// The page test's services on `PageTestFixtures`' page: the test in it is
/// left out once the fake App Store Connect has it stopped or deleted.
/// Drafts stay in memory, files in a temporary folder.
@MainActor
struct FakePageTestServices: PageTestServices {
    let fake: FakePageTestRequests
    var page: PageTestSnapshot
    var uploads = FakePageScreenshotsTransport()
    var drafts = PageTestDraftStore()
    var files = ProductPageFilesFolder(root: FileManager.default.temporaryDirectory.appending(path: "AtlasPageTestTests"))

    init(_ page: PageTestSnapshot = PageTestFixtures.snapshot(), fake: FakePageTestRequests? = nil) {
        self.page = page
        self.fake = fake ?? FakePageTestRequests(tests: [page.test?.experiment].compactMap(\.self))
    }

    var requests: any PageTestRequesting { fake }
    var transport: any PushTransport { uploads }
    var today: Date { PageTestFixtures.today }

    func snapshot(for _: StoreApp) async throws -> PageTestSnapshot {
        var page = page
        if let test = page.test {
            guard let now = fake.tests.first(where: { $0.id == test.experiment.id }) else {
                page.test = nil
                return page
            }
            page.test?.experiment.state = now.state
        } else if let made = fake.tests.first {
            page.test = PageTestAtApple(experiment: made)
        }
        return page
    }
}
