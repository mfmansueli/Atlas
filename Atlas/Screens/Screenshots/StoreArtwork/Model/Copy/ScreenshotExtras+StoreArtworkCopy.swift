//
//  ScreenshotExtras+StoreArtworkCopy.swift
//  Atlas
//

import Foundation

/// Copy to Other Languages… on Header and Search (board 94): each language
/// gets its own copy of the source's file, kept as given by hand, so it
/// can be replaced or undone there alone. The file on this Mac is shared
/// (files are named by checksum); App Store Connect gets one placement per
/// language when it's pushed.
extension ScreenshotExtras {
    /// Puts a copy of each file in `locale`, once per file: the one 16:9
    /// image that's both header and search goes once. Any deletion marked
    /// for the places it covers there is taken back.
    mutating func copyStoreArtwork(_ files: [ExtrasArtworkFile], to locale: String, at date: Date) {
        var seen: Set<String> = []
        for file in files where seen.insert(file.id).inserted && file.locale != locale {
            let copy = Self.copy(of: file, to: locale, at: date)
            artworkRemovals?.removeAll { removal in removal.locale == locale && removal.place.shows(copy.kind) }
            if artworkRemovals?.isEmpty == true { artworkRemovals = nil }
            setHandArtwork(copy)
        }
    }

    /// `file` in `locale`: the same checksum, headline, checks and loop,
    /// marked as given by hand (Undo Change then removes it instead of
    /// discarding an Autopilot file).
    static func copy(of file: ExtrasArtworkFile, to locale: String, at date: Date) -> ExtrasArtworkFile {
        var copy = file
        copy.locale = locale
        copy.byHand = ExtrasArtworkHandFile(
            fileName: file.byHand?.fileName ?? file.fileName, pixelSize: file.pixelSize, addedAt: date
        )
        return copy
    }
}
