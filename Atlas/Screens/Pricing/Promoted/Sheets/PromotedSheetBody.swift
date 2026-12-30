//
//  PromotedSheetBody.swift
//  Atlas
//

import SwiftUI

/// What a Promoted sheet holds above its footer: as tall as it needs, and
/// it scrolls when the smallest window couldn't show it all.
struct PromotedSheetBody<Content: View>: View {
    /// Opens at the end: pictures wait to be picked there.
    var startsAtEnd = false
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            padded
            ScrollView { padded }
                .defaultScrollAnchor(startsAtEnd ? .bottom : .top)
        }
        .frame(maxHeight: Metrics.promotedSheetBodyMaxHeight)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var padded: some View {
        VStack(alignment: .leading, spacing: Spacing.large) { content }
            .padding(Spacing.xLarge)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
