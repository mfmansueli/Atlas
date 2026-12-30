//
//  ReviewerFileType.swift
//  Atlas
//

import Foundation
import UniformTypeIdentifiers

/// The kinds of files App Store Connect's page takes for the reviewer. Its
/// API and Help name none, nor a largest size: this is the page's own list,
/// so a file of another kind goes in a .zip.
enum ReviewerFileType {
    static let extensions = [
        "pdf", "doc", "docx", "rtf", "pages", "xls", "xlsx", "numbers", "zip", "rar", "plist", "crash", "jpg", "jpeg", "png", "mp4", "avi",
    ]

    /// For the open panel.
    static var contentTypes: [UTType] {
        extensions.compactMap { UTType(filenameExtension: $0) }
    }

    static func accepts(_ fileName: String) -> Bool {
        extensions.contains(pathExtension(of: fileName))
    }

    static func pathExtension(of fileName: String) -> String {
        (fileName as NSString).pathExtension.lowercased()
    }

    /// The row's symbol.
    static func symbol(for fileName: String) -> String {
        switch pathExtension(of: fileName) {
        case "jpg", "jpeg", "png": "photo"
        case "mp4", "avi": "film"
        case "zip", "rar": "doc.zipper"
        default: "doc.text"
        }
    }
}
