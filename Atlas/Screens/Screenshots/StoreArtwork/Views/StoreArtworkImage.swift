//
//  StoreArtworkImage.swift
//  Atlas
//

import SwiftUI

/// A header or search image filling its frame: what's live, downloaded
/// through the services' `RemoteImageCache`, or a file waiting in Review &
/// Push, read from the app's Extras folder. A moving one plays its loop on
/// repeat, muted, unless Reduce Motion or the setting keeps it still: a
/// file's from the Extras folder, a live one's from the file Atlas pushed
/// (`liveLoop`) or else streamed from App Store Connect. A grey tile with a
/// spinner stands in while it loads.
struct StoreArtworkImage: View {
    let services: any ScreenshotsServices
    let app: StoreApp
    let content: StoreArtworkSlot.Content
    let width: CGFloat
    let height: CGFloat
    /// The pushed file whose loop plays over what's live
    /// (`StoreArtworkSlot.liveLoopFile`); nil streams a moving one instead.
    var liveLoop: ExtrasArtworkFile?

    var body: some View {
        Group {
            switch content {
            case let .live(image):
                if let local = liveLoop.flatMap(loopURL) {
                    AutoplayingLoop(url: local) { _ in
                        StoreArtworkLiveImage(services: services, image: image, width: width, height: height)
                    }
                } else {
                    RemoteAutoplayingLoop(url: image.videoURL) { _ in
                        StoreArtworkLiveImage(services: services, image: image, width: width, height: height)
                    }
                }
            case let .file(file):
                AutoplayingLoop(url: loopURL(file)) { _ in
                    ExtrasFileThumbnail(url: services.extrasFileURL(file.fileID, pathExtension: "png", for: app), pixelSize: file.pixelSize, width: width)
                }
            case .noHeader, .searchShots:
                ImageLoadingTile(isLoading: false, systemImage: nil)
            }
        }
        .frame(width: width, height: height)
        .clipped()
    }

    private func loopURL(_ file: ExtrasArtworkFile) -> URL? {
        file.loop.map { services.extrasFileURL($0.fileID, pathExtension: ExtrasArtworkLoop.pathExtension, for: app) }
    }
}
