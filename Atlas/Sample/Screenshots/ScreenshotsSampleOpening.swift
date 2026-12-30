//
//  ScreenshotsSampleOpening.swift
//  Atlas
//

import Foundation

/// Runs a scene's setup once, on the first Screenshots view model that
/// loads: a display type, a thumbnail size, an open sheet.
@MainActor
final class ScreenshotsSampleOpening {
    private var setUp: (@MainActor (ScreenshotsViewModel) async -> Void)?

    init(_ setUp: @escaping @MainActor (ScreenshotsViewModel) async -> Void) {
        self.setUp = setUp
    }

    func run(on viewModel: ScreenshotsViewModel) async {
        guard let setUp else { return }
        self.setUp = nil
        await setUp(viewModel)
    }
}
