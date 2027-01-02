//
//  DeviceCaptureReader.swift
//  Atlas
//

import Foundation

/// Reads the files chosen for Import Captures: the PNGs and JPEGs in name
/// order, and the ones inside a folder. A file that isn't an image is kept,
/// so the sheet can say so; a folder's other files aren't.
enum DeviceCaptureReader {
    static func files(from urls: [URL], securityScoped: Bool) -> [ScreenshotHandChosenFile] {
        let scoped = securityScoped ? urls.filter { $0.startAccessingSecurityScopedResource() } : []
        defer { scoped.forEach { $0.stopAccessingSecurityScopedResource() } }
        let folders = urls.filter(\.hasDirectoryPath)
        let files = urls.filter { !$0.hasDirectoryPath }
        let inside = folders.flatMap { folder in
            (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? []
        }
        return files
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
            .map(ScreenshotHandChosenFile.init(url:))
            + ScreenshotHandDrop.files(from: inside)
    }
}
