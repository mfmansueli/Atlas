//
//  ProductPageTreatmentAttributes.swift
//  Atlas
//

import Foundation

/// An `appStoreVersionExperimentTreatments` resource's attributes.
struct ProductPageTreatmentAttributes: Decodable, Sendable {
    var name: String?
    /// The name of an icon in the app's build, when the treatment has one.
    var appIconName: String?
    /// That icon's image.
    var appIcon: BuildIconAssetAttributes.IconAsset?
    /// ISO 8601; set once it was applied to the original page.
    var promotedDate: String?

    private enum CodingKeys: String, CodingKey {
        case name, appIconName, appIcon, promotedDate
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try? container.decodeIfPresent(String.self, forKey: .name)
        appIconName = try? container.decodeIfPresent(String.self, forKey: .appIconName)
        appIcon = try? container.decodeIfPresent(BuildIconAssetAttributes.IconAsset.self, forKey: .appIcon)
        promotedDate = try? container.decodeIfPresent(String.self, forKey: .promotedDate)
    }
}
