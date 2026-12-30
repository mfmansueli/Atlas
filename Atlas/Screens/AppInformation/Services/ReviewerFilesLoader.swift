//
//  ReviewerFilesLoader.swift
//  Atlas
//

import Foundation

/// Reads the files App Store Connect has for the reviewer with a version's
/// App Review details
/// (`GET /v1/appStoreReviewDetails/{id}/appStoreReviewAttachments`).
struct ReviewerFilesLoader: Sendable {
    let client: AppStoreConnectClient

    private struct Attributes: Decodable, Sendable {
        var fileName: String?
        var fileSize: Int?
        var assetDeliveryState: ScreenshotDeliveryState?
    }

    func files(detailID: String) async throws -> [ReviewerFile] {
        let query = [
            URLQueryItem(name: "fields[appStoreReviewAttachments]", value: "fileName,fileSize,assetDeliveryState"),
            URLQueryItem(name: "limit", value: "200"),
        ]
        let resources: [AppStoreConnectResource<Attributes>] = try await client.allPages(
            of: "/v1/appStoreReviewDetails/\(detailID)/appStoreReviewAttachments", query: query
        )
        return resources.map { resource in
            ReviewerFile(
                id: resource.id, fileName: resource.attributes.fileName ?? resource.id, fileSize: resource.attributes.fileSize,
                state: Self.state(resource.attributes.assetDeliveryState)
            )
        }
    }

    /// One reserved and never uploaded can't be read either.
    private static func state(_ delivery: ScreenshotDeliveryState?) -> ReviewerFile.State {
        switch delivery?.state {
        case "UPLOAD_COMPLETE": .processing
        case "FAILED", "AWAITING_UPLOAD": .failed
        default: .ready
        }
    }
}
