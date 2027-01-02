//
//  FittingScrollView.swift
//  Atlas
//

import SwiftUI

/// Content at its own height, which scrolls once it's taller than
/// `maxHeight`: the middle of a sheet that's never taller than its window.
struct FittingScrollView<Content: View>: View {
    let maxHeight: CGFloat
    @ViewBuilder let content: Content

    /// The content's own height; nil until it's measured.
    @State private var contentHeight: CGFloat?

    var body: some View {
        ScrollView(.vertical) {
            content
                .onGeometryChange(for: CGFloat.self) { $0.size.height.rounded(.up) } action: { contentHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: min(contentHeight ?? maxHeight, maxHeight))
    }
}

#Preview {
    FittingScrollView(maxHeight: 200) {
        Text(verbatim: "Sunset Journal")
            .frame(maxWidth: .infinity)
            .padding()
    }
    .frame(width: 320)
}
