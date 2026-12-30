//
//  SampleNeedShots.swift
//  Atlas
//

import SwiftUI

/// Lumen's five finished iPhone screenshots, side by side.
struct SampleNeedShots: View {
    @State private var images: [Int: CGImage] = [:]
    @Environment(\.displayScale) private var displayScale

    private static let slots = 0..<5

    var body: some View {
        HStack(spacing: Spacing.small) {
            ForEach(Self.slots, id: \.self) { slot in
                tile(images[slot])
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("5 finished screenshots", comment: "kind:accessibility-label · made earlier by Autopilot"))
        .task {
            let renderer = SampleScreenshotsServices()
            let pixelWidth = Int(Metrics.sampleShotWidth * displayScale)
            for slot in Self.slots {
                images[slot] = renderer.finishedImage(slot: slot, pixelWidth: pixelWidth)
                await Task.yield()
            }
        }
    }

    private func tile(_ image: CGImage?) -> some View {
        ZStack {
            if let image {
                Image(decorative: image, scale: displayScale)
                    .resizable()
            } else {
                Palette.skeleton
            }
        }
        .frame(width: Metrics.sampleShotWidth, height: Metrics.sampleShotWidth * Metrics.sampleShotRatio)
        .clipShape(RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.field, style: .continuous)
                .strokeBorder(Palette.separator2, lineWidth: 0.5)
        }
    }
}

#Preview {
    SampleNeedShots()
        .padding()
}
