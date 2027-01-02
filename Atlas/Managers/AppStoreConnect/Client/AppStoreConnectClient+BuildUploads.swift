//
//  AppStoreConnectClient+BuildUploads.swift
//  Atlas
//

import Foundation

extension AppStoreConnectClient {
    /// The tries to send a build for one version of the app, newest first,
    /// each with the build that came out of it
    /// (`GET /v1/apps/{id}/buildUploads`). One Apple refused while
    /// processing is only here, never among the builds.
    func buildUploads(
        appID: String, versionString: String, platform: String?, limit: Int = 10
    ) async throws -> [AppInformationResourceDocument<BuildUploadAttributes>.Resource] {
        var query = [
            URLQueryItem(name: "filter[cfBundleShortVersionString]", value: versionString),
            URLQueryItem(name: "sort", value: "-uploadedDate"),
            URLQueryItem(
                name: "fields[buildUploads]", value: "cfBundleShortVersionString,cfBundleVersion,createdDate,uploadedDate,state,platform,build"
            ),
            URLQueryItem(name: "fields[builds]", value: "version"),
            URLQueryItem(name: "include", value: "build"),
            URLQueryItem(name: "limit", value: String(limit)),
        ]
        if let platform { query.append(URLQueryItem(name: "filter[platform]", value: platform)) }
        let page: AppStoreConnectLinkedPage<BuildUploadAttributes> = try await get(url("/v1/apps/\(appID)/buildUploads", query: query))
        return page.data
    }
}
