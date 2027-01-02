//
//  LivePageTestServices.swift
//  Atlas
//

import Foundation

/// The real `PageTestServices`. `client` always asks Apple: a test somebody
/// started or stopped elsewhere shows as soon as the page opens.
@MainActor
struct LivePageTestServices: PageTestServices {
    let client: AppStoreConnectClient
    var drafts: PageTestDraftStore = .shared
    var files: ProductPageFilesFolder = .pageTests

    var requests: any PageTestRequesting { client }
    var transport: any PushTransport { client }

    func snapshot(for app: StoreApp) async throws -> PageTestSnapshot {
        try await PageTestReader(client: client).snapshot(for: app)
    }
}
