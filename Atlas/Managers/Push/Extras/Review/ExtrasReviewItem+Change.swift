//
//  ExtrasReviewItem+Change.swift
//  Atlas
//

import Foundation

/// What a header or search item changes on its language's page, in Review
/// & Push's words (board 94): "Header added", "Search results artwork
/// replaced", "Header deleted". The one 16:9 image names both places.
extension ExtrasReviewItem {
    /// Each place it changes, header first, with what happens there.
    var placeChanges: [(place: StoreArtworkPlace, title: String)] {
        switch content {
        case let .artwork(kind):
            StoreArtworkPlace.allCases.filter { $0.shows(kind) }.map { place in
                (place, livePlaces.contains(place)
                    ? String(localized: "\(place.title) replaced", comment: "kind:label · Review & Push, Header and search")
                    : String(localized: "\(place.title) added", comment: "kind:label · Review & Push, Header and search"))
            }
        case let .artworkRemoval(place):
            [(place, String(localized: "\(place.title) deleted", comment: "kind:label · Review & Push, Header and search"))]
        case .appPreview:
            []
        }
    }

    /// A header or search image, or one of them deleted.
    var isStoreArtwork: Bool {
        switch content {
        case let .artwork(kind): AutopilotArtworkKind.storeArtwork.contains(kind)
        case .artworkRemoval: true
        case .appPreview: false
        }
    }
}
