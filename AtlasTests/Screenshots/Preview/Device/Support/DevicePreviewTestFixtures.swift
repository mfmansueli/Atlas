//
//  DevicePreviewTestFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Screenshots and pages for Preview's tests, without images behind them.
enum DevicePreviewTestFixtures {
    static let texts = DevicePageTexts(name: "Quiet Timer", subtitle: "A timer for your wrist", description: "Turn the crown.")

    static func live(_ id: String) -> LiveScreenshot {
        LiveScreenshot(id: id, fileName: "\(id).png", checksum: "sum-\(id)")
    }

    static func file(_ id: String) -> ScreenshotHandFile {
        ScreenshotHandFile(
            id: id, fileName: "\(id).png", checksum: "sum-\(id)", pixelSize: PixelSize(width: 422, height: 514), byteCount: 1, addedAt: .distantPast
        )
    }

    /// The screenshot in `slot`, showing what's live there unless it has an
    /// image of its own.
    static func cell(
        _ slot: Int, state: ScreenshotCellState = .uploadedByHand, image: CellImageSource? = nil, live: LiveScreenshot? = nil
    ) -> ScreenshotCell {
        ScreenshotCell(
            key: ScreenshotCellKey(locale: "en-US", displayType: .watch, slot: slot), state: state,
            image: image ?? live.map(CellImageSource.live) ?? .none, caption: nil, capture: nil, checks: [], showsPrimaryInterface: false,
            proposal: nil, live: live
        )
    }

    /// Screenshots that are all live, in this order.
    static func shots(_ ids: String...) -> DevicePreview.Shots {
        let live = ids.map(live)
        return DevicePreview.Shots(live: live, cells: live.enumerated().map { cell($0.offset, live: $0.element) })
    }

    static func preview(
        _ own: DevicePreview.Shots, primary: DevicePreview.Shots = DevicePreview.Shots(), waiting: [ListingField: String] = [:],
        hasOnlyNewCaption: (ScreenshotCell) -> Bool = { _ in false }
    ) -> DevicePreview {
        DevicePreview(own: own, primary: primary, texts: texts, waiting: waiting, hasOnlyNewCaption: hasOnlyNewCaption)
    }
}
