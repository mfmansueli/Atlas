//
//  DeviceCaptureSizeChoice.swift
//  Atlas
//

import Foundation

/// OneSize (board 117, README-DS §32): Apple Watch files of more than one
/// size. The one the app already uses starts chosen; the files of the
/// others stay out.
struct DeviceCaptureSizeChoice: Hashable, Sendable {
    let files: [ScreenshotHandChosenFile]
    let sizes: [DeviceCaptureSize]
    var selected: PixelSize

    /// Nil with one size or none: there's nothing to choose.
    init?(files: [ScreenshotHandChosenFile], sizes: [DeviceCaptureSize]) {
        guard sizes.count > 1, let first = sizes.first else { return nil }
        self.files = files
        self.sizes = sizes
        selected = first.size
    }

    var title: String { String(localized: "Choose one size", comment: "kind:sheet-title · Import Captures, Apple Watch") }

    var message: String {
        sizes.count == 2
            ? String(
                localized: "Apple keeps one Apple Watch size per app, the same in every language. Your files have two.",
                comment: "kind:description · Import Captures, Apple Watch files of two sizes"
            )
            : String(
                localized: "Apple keeps one Apple Watch size per app, the same in every language. Your files have \(sizes.count).",
                comment: "kind:description · Import Captures, Apple Watch files of several sizes"
            )
    }

    /// The chosen size's files, with the ones no size takes: those say why
    /// they stay out.
    var chosenFiles: [ScreenshotHandChosenFile] {
        let others = Set(sizes.map(\.size)).subtracting([selected])
        return files.filter { file in file.pixelSize.map { !others.contains($0) } ?? true }
    }
}
