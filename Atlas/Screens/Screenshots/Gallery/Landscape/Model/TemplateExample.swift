//
//  TemplateExample.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// The drawn windows landscape previews use before the app has captures:
/// the sample app's, which never go in the person's set.
@MainActor
enum TemplateExample {
    private static let windows = MockLumenCaptureRenderer()

    nonisolated static func capture(on display: ScreenshotDisplayType, slot: Int) -> ScreenshotCapture {
        ScreenshotsSampleData.capture(
            locale: "en-US", display: display, slot: slot % ScreenshotsSampleData.slotNames.count,
            pixelSize: display == .mac ? SampleEveryDevice.macCaptureSize : SampleEveryDevice.visionCaptureSize
        )
    }

    /// `job` with its example window, `pixelWidth` pixels wide.
    static func image(of job: RenderJob, pixelWidth: Int) -> CGImage? {
        let window = job.capture.flatMap { windows.image(for: $0, pixelWidth: pixelWidth) }
        return ScreenshotImageRenderer.image(layout: job.layout, capture: window, pixelWidth: pixelWidth)
    }
}
