//
//  ProductPageTreatment.swift
//  Atlas
//

import Foundation

/// One variant of a Product Page Optimization test, e.g. “Outcome”
/// against the current page's “Interface”.
struct ProductPageTreatment: Codable, Hashable, Sendable, Identifiable {
    var id: String
    var name: String?
    /// The icon of the build it shows; nil when it keeps the app's icon.
    var iconName: String?
    /// Where Apple serves that icon, its size left open (`{w}x{h}`).
    var iconURLTemplate: String?
    /// When it was applied to the original page, after the test.
    var promotedDate: Date?

    init(id: String, name: String? = nil, iconName: String? = nil, iconURLTemplate: String? = nil, promotedDate: Date? = nil) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.iconURLTemplate = iconURLTemplate
        self.promotedDate = promotedDate
    }

    init(_ resource: ScreenshotAPIResource<ProductPageTreatmentAttributes>) {
        let attributes = resource.attributes
        self.init(
            id: resource.id, name: attributes?.name, iconName: attributes?.appIconName, iconURLTemplate: attributes?.appIcon?.templateUrl,
            promotedDate: AppStoreConnectDate.date(attributes?.promotedDate)
        )
    }
}
