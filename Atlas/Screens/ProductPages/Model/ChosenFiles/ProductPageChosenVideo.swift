//
//  ProductPageChosenVideo.swift
//  Atlas
//

import Foundation

/// One video picked with Choose App Previews… for a page, as read from
/// disk: its name, its bytes, its size in pixels as it plays (turned by its
/// transform) and its length; nil when Atlas can't read them.
struct ProductPageChosenVideo: Hashable, Sendable {
    let fileName: String
    let data: Data
    let pixelSize: PixelSize?
    let seconds: Double?
    /// Read from the file; nil when Atlas couldn't, and then it isn't held
    /// against the video.
    var framesPerSecond: Double?
    var codec: AppPreviewFacts.Codec?
    /// 0 without a sound track.
    var audioChannels: Int?

    init(
        fileName: String, data: Data, pixelSize: PixelSize?, seconds: Double?, framesPerSecond: Double? = nil, codec: AppPreviewFacts.Codec? = nil,
        audioChannels: Int? = nil
    ) {
        self.fileName = fileName
        self.data = data
        self.pixelSize = pixelSize
        self.seconds = seconds
        self.framesPerSecond = framesPerSecond
        self.codec = codec
        self.audioChannels = audioChannels
    }

    /// As `AppPreviewInspector` read the file; nil `facts` when it isn't a
    /// video.
    init(fileName: String, data: Data, facts: AppPreviewFacts?) {
        self.init(
            fileName: fileName, data: data, pixelSize: facts?.pixelSize, seconds: facts.flatMap { $0.seconds.isFinite ? $0.seconds : nil },
            framesPerSecond: facts?.framesPerSecond, codec: facts?.codec, audioChannels: facts?.audioChannels
        )
    }
}
