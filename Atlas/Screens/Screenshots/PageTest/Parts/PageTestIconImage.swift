//
//  PageTestIconImage.swift
//  Atlas
//

import SwiftUI

/// The icon a version shows: the app's, one of its build, or an image
/// chosen on this Mac.
struct PageTestIconImage: View {
    let icon: PageTestCard.Icon
    let model: PageTestModel
    let side: CGFloat

    @Environment(\.displayScale) private var displayScale
    @State private var chosen: CGImage?

    var body: some View {
        switch icon {
        case .app:
            AppIconTile(name: model.app.name, icon: model.app.icon, size: side)
        case let .named(name, template):
            AppIconTile(name: name, icon: model.services.icon(named: name, template: template, side: Int(side * max(2, displayScale))), size: side)
        case let .file(url):
            Group {
                if let chosen {
                    Image(decorative: chosen, scale: 1)
                        .resizable()
                        .scaledToFill()
                } else {
                    ImageLoadingTile(systemImage: nil, controlSize: .mini)
                }
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: side * 0.225, style: .continuous))
            .accessibilityHidden(true)
            .task(id: url) { chosen = await PageShotsThumbnailLoader.image(at: url, maxPixel: Int(side * max(2, displayScale))) }
        }
    }
}
