//
//  DeviceCaptureSize.swift
//  Atlas
//

import Foundation

/// One Apple Watch size among the files chosen (board 117, OneSize): how
/// many files have it, whether the app already uses it, and what choosing
/// it means for the other languages.
struct DeviceCaptureSize: Hashable, Sendable, Identifiable {
    let size: PixelSize
    let fileCount: Int
    let isInUse: Bool
    /// The other languages with Apple Watch screenshots: of this size when
    /// it's in use, of another one otherwise.
    let otherLanguages: [String]
    /// The first file of this size, for the row's picture.
    let sample: ScreenshotHandChosenFile

    var id: PixelSize { size }

    /// "422 × 514 px · 5 files".
    var title: String {
        let pixels = DeviceSpec.pixelsTitle(size)
        return fileCount == 1
            ? String(localized: "\(pixels) · 1 file", comment: "kind:label · Import Captures, an Apple Watch size")
            : String(localized: "\(pixels) · \(fileCount) files", comment: "kind:label · Import Captures, an Apple Watch size")
    }

    /// "Ultra 3 and Ultra 4. German and Japanese already use it."
    var detail: String {
        let models = DeviceSpec.watchModels(for: size).map { "\($0)." }
        let languages = isInUse ? Self.useText(otherLanguages) : Self.redoText(otherLanguages)
        return [models, languages].compactMap(\.self).joined(separator: " ")
    }

    /// "422 by 514 pixels, 5 files, in use, selected, 1 of 2".
    func accessibilityText(isSelected: Bool, position: Int, of count: Int) -> String {
        var parts = [
            DeviceSpec.spokenPixels(size),
            fileCount == 1
                ? String(localized: "1 file", comment: "kind:a11y · Import Captures, an Apple Watch size")
                : String(localized: "\(fileCount) files", comment: "kind:a11y · Import Captures, an Apple Watch size"),
        ]
        if isInUse { parts.append(String(localized: "in use", comment: "kind:a11y · Import Captures, the Apple Watch size the app has")) }
        if isSelected { parts.append(String(localized: "selected", comment: "kind:a11y")) }
        parts.append(String(localized: "\(position) of \(count)", comment: "kind:a11y · a choice’s place in its list"))
        return parts.joined(separator: ", ")
    }

    /// The accepted sizes among `files`: the one in use first, then the one
    /// most files have.
    static func sizes(
        in files: [ScreenshotHandChosenFile], spec: DeviceSpec, inUse: PixelSize?, otherLanguages: (PixelSize) -> [String]
    ) -> [DeviceCaptureSize] {
        var found: [PixelSize: [ScreenshotHandChosenFile]] = [:]
        for file in files {
            guard let size = file.pixelSize, spec.accepts(size) else { continue }
            found[size, default: []].append(file)
        }
        return found.compactMap { size, files in
            files.first.map {
                DeviceCaptureSize(size: size, fileCount: files.count, isInUse: size == inUse, otherLanguages: otherLanguages(size), sample: $0)
            }
        }
        .sorted { lhs, rhs in
            if lhs.isInUse != rhs.isInUse { return lhs.isInUse }
            if lhs.fileCount != rhs.fileCount { return lhs.fileCount > rhs.fileCount }
            return lhs.size.height > rhs.size.height
        }
    }

    private static func useText(_ languages: [String]) -> String? {
        switch languages.count {
        case 0: nil
        case 1: String(localized: "\(languages[0]) already uses it.", comment: "kind:label · Import Captures, the Apple Watch size in use")
        default: String(localized: "\(names(languages)) already use it.", comment: "kind:label · Import Captures, the Apple Watch size in use")
        }
    }

    static func redoText(_ languages: [String]) -> String? {
        guard !languages.isEmpty else { return nil }
        return String(
            localized: "\(names(languages)) would need new screenshots in this size.",
            comment: "kind:label · Import Captures, another Apple Watch size than the other languages’"
        )
    }

    /// "German and Japanese", or "12 languages" past three.
    private static func names(_ languages: [String]) -> String {
        languages.count > 3
            ? String(localized: "\(languages.count) languages", comment: "kind:label")
            : languages.formatted(.list(type: .and))
    }
}
