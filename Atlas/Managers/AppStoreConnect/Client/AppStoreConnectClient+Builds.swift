//
//  AppStoreConnectClient+Builds.swift
//  Atlas
//

import Foundation

// What's inside the build attached to a version: App Store Connect lists
// the icons it extracted from the binary, one per platform the build
// carries. The latest build's icon is the app's icon in the library.
extension AppStoreConnectClient {
    /// The types of the icons in a build (`GET /v1/builds/{id}/icons`).
    func buildIconTypes(buildID: String) async throws -> [String] {
        let query = [URLQueryItem(name: "fields[buildIcons]", value: "iconType"), URLQueryItem(name: "limit", value: "50")]
        let icons: [AppStoreConnectResource<BuildIconAttributes>] = try await allPages(of: "/v1/builds/\(buildID)/icons", query: query)
        return icons.compactMap(\.attributes.iconType)
    }

    /// The icons of a build a page test can show, by name: the ones the app
    /// can switch to. Apple lists one per size or platform; each name once.
    func buildTestIcons(buildID: String) async throws -> [BuildIcon] {
        let query = [URLQueryItem(name: "fields[buildIcons]", value: "iconType,name,iconAsset"), URLQueryItem(name: "limit", value: "200")]
        let icons: [AppStoreConnectResource<BuildIconAttributes>] = try await allPages(of: "/v1/builds/\(buildID)/icons", query: query)
        var names: Set<String> = []
        return icons.compactMap { icon in
            guard icon.attributes.iconType == BuildIconAttributes.alternateExperiment, let name = icon.attributes.name,
                  names.insert(name).inserted else { return nil }
            return BuildIcon(name: name, urlTemplate: icon.attributes.iconAsset?.templateUrl)
        }
    }

    /// Whether the build attached to the version has an Apple Watch app;
    /// false when no build is attached.
    func versionHasWatchApp(versionID: String) async throws -> Bool {
        guard let build = try await versionBuild(versionID: versionID) else { return false }
        return try await buildIconTypes(buildID: build.id).contains(BuildIconAttributes.watchAppStore)
    }

    /// Whether the build attached to the version holds an Apple Watch app and
    /// no iPhone one, by its bundles. App Store Connect has no field saying
    /// "only for Apple Watch", so anything short of the whole list, typed,
    /// with a watch app and no app beside it says no. A watch-only app may
    /// still list the empty iPhone app Xcode wraps it in, which also says no.
    func versionIsWatchOnly(versionID: String) async throws -> Bool {
        guard let build = try await versionBuild(versionID: versionID) else { return false }
        let page: BuildBundlesDocument = try await get(url("/v1/builds/\(build.id)", query: [
            URLQueryItem(name: "include", value: "buildBundles"),
            URLQueryItem(name: "fields[builds]", value: "buildBundles"),
            URLQueryItem(name: "fields[buildBundles]", value: "bundleType"),
            URLQueryItem(name: "limit[buildBundles]", value: "\(BuildBundlesDocument.limit)"),
        ]))
        return page.isWatchOnly
    }

    /// The app's icon, `side` pixels square, from its most recently
    /// uploaded build that has one (`GET /v1/builds?filter[app]=…`). Nil
    /// before App Store Connect has processed a build.
    func appIconURL(appID: String, side: Int = 256) async throws -> URL? {
        let page: BuildsPage = try await get(url("/v1/builds", query: [
            URLQueryItem(name: "filter[app]", value: appID),
            URLQueryItem(name: "sort", value: "-uploadedDate"),
            URLQueryItem(name: "fields[builds]", value: "iconAssetToken"),
            URLQueryItem(name: "limit", value: "5"),
        ]))
        return page.data.lazy.compactMap { $0.attributes?.iconAssetToken?.url(side: side) }.first
    }

    /// Just the builds' icons; a build still processing may come without.
    private struct BuildsPage: Decodable {
        var data: [BuildsPageBuild]
    }

    private struct BuildsPageBuild: Decodable {
        var attributes: BuildIconAssetAttributes?
    }
}
