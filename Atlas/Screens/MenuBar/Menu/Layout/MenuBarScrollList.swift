//
//  MenuBarScrollList.swift
//  Atlas
//

import SwiftUI

/// The part of the menu that scrolls when the screen is short for it. Where
/// it goes on, above and below, it fades out before a chevron, as a long
/// macOS menu does; a list that fits shows neither. The content gets the
/// proxy, to bring what it opens into view.
struct MenuBarScrollList<Content: View>: View {
    @ViewBuilder let content: (ScrollViewProxy) -> Content

    @State private var hidden = HiddenEdges()

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Metrics.menuBarRowSpacing) { content(proxy) }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .onScrollGeometryChange(for: HiddenEdges.self) { HiddenEdges($0) } action: { _, new in hidden = new }
        .mask {
            VStack(spacing: 0) {
                chevronRoom(isShown: hidden.above)
                fade(isShown: hidden.above, from: .clear, to: .black)
                Rectangle()
                fade(isShown: hidden.below, from: .black, to: .clear)
                chevronRoom(isShown: hidden.below)
            }
        }
        .overlay(alignment: .top) { chevron("chevron.compact.up", isShown: hidden.above) }
        .overlay(alignment: .bottom) { chevron("chevron.compact.down", isShown: hidden.below) }
        .layoutValue(key: MenuBarMenuLayout.Scrolls.self, value: true)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("menuBar.list")
    }

    /// The chevron's own strip: no row shows behind it.
    private func chevronRoom(isShown: Bool) -> some View {
        Rectangle()
            .opacity(isShown ? 0 : 1)
            .frame(height: Metrics.menuBarListFade)
    }

    private func fade(isShown: Bool, from start: Color, to end: Color) -> some View {
        LinearGradient(colors: [isShown ? start : .black, isShown ? end : .black], startPoint: .top, endPoint: .bottom)
            .frame(height: Metrics.menuBarListFade)
    }

    @ViewBuilder
    private func chevron(_ name: String, isShown: Bool) -> some View {
        if isShown {
            Image(systemName: name)
                .atlasTextStyle(.headline)
                .foregroundStyle(Palette.label2)
                .frame(height: Metrics.menuBarListFade)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    /// Whether rows are scrolled out above and below.
    private struct HiddenEdges: Equatable {
        var above = false
        var below = false

        init() {}

        init(_ geometry: ScrollGeometry) {
            let top = geometry.contentOffset.y + geometry.contentInsets.top
            above = top > 1
            below = geometry.contentSize.height - top - geometry.containerSize.height > 1
        }
    }
}
