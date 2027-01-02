//
//  PageTestShotImage.swift
//  Atlas
//

import SwiftUI

/// One screenshot of a version's card, its top in view, as wide as its
/// share of the card: a spinner until it's read, the bare tile when there
/// is none.
struct PageTestShotImage: View {
    let shot: PageTestShot?
    let model: PageTestModel
    let height: CGFloat

    @Environment(\.displayScale) private var displayScale
    @State private var picture: CGImage?
    @State private var isLoading = true

    var body: some View {
        Color.clear
            .overlay(alignment: .top) {
                if let picture {
                    Image(decorative: picture, scale: 1)
                        .resizable()
                        .scaledToFill()
                } else {
                    ImageLoadingTile(isLoading: isLoading && shot != nil, systemImage: nil, controlSize: .mini)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
            .accessibilityHidden(true)
            .task(id: shot) {
                guard let shot else { return }
                isLoading = true
                picture = await model.picture(of: shot, maxPixel: Int(Metrics.pageTestShotHeight * max(2, displayScale) * 2))
                isLoading = false
            }
    }
}
