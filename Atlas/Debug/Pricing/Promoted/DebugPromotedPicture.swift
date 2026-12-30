//
//  DebugPromotedPicture.swift
//  Atlas
//

#if DEBUG
import AppKit
import SwiftUI

/// DEBUG-only: made-up pictures of Lumen's purchases, a white symbol on a
/// gradient, as 1024 × 1024 PNGs the picture check passes.
@MainActor
enum DebugPromotedPicture {
    case annual
    case lifetime
    case monthly
    case night
    case journal

    private var colors: [Color] {
        switch self {
        case .annual: [Color(red: 0.55, green: 0.45, blue: 0.98), Color(red: 0.27, green: 0.16, blue: 0.68)]
        case .lifetime: [Color(red: 1.0, green: 0.68, blue: 0.32), Color(red: 0.84, green: 0.33, blue: 0.13)]
        case .monthly: [Color(red: 0.40, green: 0.72, blue: 1.0), Color(red: 0.08, green: 0.36, blue: 0.80)]
        case .night: [Color(red: 0.16, green: 0.20, blue: 0.46), Color(red: 0.05, green: 0.06, blue: 0.18)]
        case .journal: [Color(red: 0.36, green: 0.78, blue: 0.66), Color(red: 0.06, green: 0.42, blue: 0.42)]
        }
    }

    private var symbol: String {
        switch self {
        case .annual, .monthly: "moon.fill"
        case .lifetime: "sun.max.fill"
        case .night: "moon.stars.fill"
        case .journal: "book.closed.fill"
        }
    }

    var fileName: String { "\(self).png" }

    var png: Data {
        let renderer = ImageRenderer(content: picture)
        renderer.scale = 2
        renderer.isOpaque = true
        guard let image = renderer.cgImage.flatMap(PromotedPictureCheck.flattened) else { return Data() }
        return NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) ?? Data()
    }

    /// Written once, as Apple's address in the sample versions.
    var url: URL {
        let url = PromotedPictureFolder.temporary.root.appending(path: "samples/\(fileName)")
        if !FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) {
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? png.write(to: url, options: .atomic)
        }
        return url
    }

    /// Kept as a chosen file.
    func file(appID: StoreApp.ID) -> PromotedPictureFile? {
        try? PromotedPictureFolder.shared.save(png, fileName: fileName, appID: appID)
    }

    private var picture: some View {
        LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            .overlay {
                Image(systemName: symbol)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(.white)
                    .padding(130)
            }
            .frame(width: 512, height: 512)
    }
}
#endif
