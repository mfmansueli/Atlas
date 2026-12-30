//
//  StoreVersionTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: the version tabs', the bar's and the Store Page's sizes in
/// `Metrics` are the ones `design-tokens.json → storeVersion` holds.
@Suite("Store version tokens")
struct StoreVersionTokensTests {
    private static let metrics: [String: Double] = [
        "tabsRadius": Metrics.versionTabsRadius,
        "tabsPadding": Metrics.versionTabsPadding,
        "tabRadius": Metrics.versionTabRadius,
        "tabMinWidth": Metrics.versionTabMinWidth,
        "tabHeight": Metrics.versionTabHeight,
        "tabIcon": Metrics.versionTabIcon,
        "tabIconGap": Metrics.versionTabIconGap,
        "barMinHeight": Metrics.versionBarMinHeight,
        "barTextMinWidth": Metrics.versionBarTextMinWidth,
        "barTextSpacing": Metrics.versionBarTextSpacing,
        "barTrailing": Metrics.versionBarTrailing,
        "edge": Metrics.versionEdge,
        "edgeContrast": Metrics.versionEdgeContrast,
        "headerMinHeight": Metrics.storePageHeaderMinHeight,
        "blockSpacing": Metrics.storePageBlockSpacing,
        "readTextPadding": Metrics.readTextPadding,
        "readTextSpacing": Metrics.readTextSpacing,
        "readTextSkeletonHeight": Metrics.readTextSkeletonHeight,
        "previewWidth": Metrics.storePreviewWidth,
        "previewMinPageWidth": Metrics.storePreviewMinPageWidth,
        "previewUnderline": Metrics.storePreviewUnderline,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let group = try #require((object as? [String: Any])?["storeVersion"] as? [String: Any], "design-tokens.json has a storeVersion group")
        #expect(Set(group.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            #expect((group[name] as? NSNumber)?.doubleValue == value, "\(name)")
        }
    }
}
