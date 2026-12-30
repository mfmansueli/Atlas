//
//  AppTagsTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: App Tags' sizes in `Metrics` are the ones
/// `design-tokens.json → appTags` holds.
@Suite("App Tags tokens")
struct AppTagsTokensTests {
    private static let metrics: [String: Double] = [
        "rowMinHeight": Metrics.appTagRowMinHeight,
        "rowPadding": Metrics.appTagRowPadding,
        "rowGap": Metrics.appTagRowGap,
        "previewWidth": Metrics.appTagsPreviewWidth,
        "previewMinPageWidth": Metrics.appTagsPreviewMinPageWidth,
        "previewPadding": Metrics.appTagsPreviewPadding,
        "previewGap": Metrics.appTagsPreviewGap,
        "previewIcon": Metrics.appTagsPreviewIcon,
        "previewButton": Metrics.appTagsPreviewButton,
        "chipHeight": Metrics.appTagChipHeight,
        "chipSpacing": Metrics.appTagChipSpacing,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let group = try #require((object as? [String: Any])?["appTags"] as? [String: Any], "design-tokens.json has an appTags group")
        #expect(Set(group.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            #expect((group[name] as? NSNumber)?.doubleValue == value, "\(name)")
        }
    }

    /// The preview shows from a 760 pt page, its paddings included.
    @Test func theListAndThePreviewFillTheNarrowestPageWithBoth() {
        let page = 2 * Spacing.xLarge + Metrics.appTagsListMinWidth + Spacing.large + Metrics.appTagsPreviewWidth
        #expect(page == Metrics.appTagsPreviewMinPageWidth)
    }
}
