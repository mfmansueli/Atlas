//
//  AssetLibraryRequests+Screenshots.swift
//  Atlas
//

import Foundation

/// Screenshots in the App Asset Library: iPhone Duo's, which have no set
/// of their own in Apple's API.
extension AssetLibraryRequests {
    /// `GET /v1/appStoreVersionLocalizations/{id}/placements` of the
    /// screenshots in `groups`, in their order, each with its image.
    static func screenshotPlacementsPath(localizationID: String, groups: [String]) -> String {
        "/v1/appStoreVersionLocalizations/\(localizationID)/placements?filter%5BplacementType%5D=\(ScreenshotPlacement.type)"
            + "&filter%5BplacementGroup%5D=\(list(groups))&sort=placementGroupPosition&include=image&limit=200"
    }

    /// `GET /v1/appAssetLibraries/{id}/images`: whether the library has any
    /// screenshot of these specifications, before every language is read.
    static func screenshotImagesPath(libraryID: String, specIDs: [String]) -> String {
        "/v1/appAssetLibraries/\(libraryID)/images?filter%5Bcategory%5D=\(ScreenshotPlacement.category)"
            + (specIDs.isEmpty ? "" : "&filter%5BspecId%5D=\(list(specIDs))") + "&limit=1"
    }

    static func hasImages(in data: Data) throws -> Bool {
        try !page(in: data).data.isEmpty
    }

    /// A localization's placed screenshots, `groups` one after the other,
    /// each group in its order. One without an image linked is left out.
    static func placedScreenshots(in data: Data, groups: [String]) throws -> [LiveScreenshot] {
        let page = try page(in: data)
        let images = Dictionary((page.included ?? []).map { ($0.id, $0.attributes) }, uniquingKeysWith: { first, _ in first })
        let screenshots = page.data.compactMap { placement -> LiveScreenshot? in
            guard let group = placement.attributes?.placementGroup, groups.contains(group),
                  let imageID = placement.related(AssetLibraryMedia.image.relationship).first?.id else { return nil }
            let image = images[imageID] ?? nil
            let size = image?.image.flatMap { image in image.width.flatMap { width in image.height.map { PixelSize(width: width, height: $0) } } }
            return LiveScreenshot(
                id: placement.id, fileName: image?.fileName ?? "", checksum: ScreenshotLibraryName.checksum(in: image?.referenceName),
                pixelSize: size, imageURLTemplate: image?.image?.templateUrl, deliveryState: deliveryState(image?.state),
                placement: ScreenshotPlacement(imageID: imageID, group: group)
            )
        }
        return groups.flatMap { group in screenshots.filter { $0.placement?.group == group } }
    }

    /// The image's state in the words of a set's screenshot.
    private static func deliveryState(_ state: String?) -> ScreenshotDeliveryState? {
        guard let state else { return nil }
        let status = AssetLibraryAssetStatus(state: state)
        if status.isReady { return ScreenshotDeliveryState(state: "COMPLETE") }
        return ScreenshotDeliveryState(state: state == "REJECTED" ? "COMPLETE" : state)
    }

    private static func page(in data: Data) throws -> ScreenshotAPIDocument<AssetLibraryPlacementAttributes, AssetLibraryFileAttributes> {
        do {
            return try JSONDecoder().decode(ScreenshotAPIDocument<AssetLibraryPlacementAttributes, AssetLibraryFileAttributes>.self, from: data)
        } catch {
            throw AppStoreConnectError.unexpectedPayload
        }
    }

    private static func list(_ values: [String]) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_."))
        return values.compactMap { $0.addingPercentEncoding(withAllowedCharacters: allowed) }.joined(separator: "%2C")
    }
}
