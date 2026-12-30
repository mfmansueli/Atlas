//
//  SetupStepPage.swift
//  Atlas
//

import SwiftUI

/// A first-run step under the compact welcome header: the title and its
/// cards in the middle, scrolling when the window is short, and the footer
/// always in sight at the bottom.
struct SetupStepPage<Content: View, Footer: View>: View {
    var isShort = false
    /// How wide the column gets.
    var width: CGFloat = SetupStepMetrics.column
    @ViewBuilder let content: () -> Content
    @ViewBuilder let footer: () -> Footer

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: isShort ? Spacing.medium : Spacing.large, content: content)
                    .frame(maxWidth: width)
                    .padding(.horizontal, Spacing.xxxLarge)
                    .padding(.vertical, isShort ? Spacing.medium : Spacing.xLarge)
                    .frame(maxWidth: .infinity)
            }
            .defaultScrollAnchor(.center, for: .alignment)
            .scrollBounceBehavior(.basedOnSize)
            footer()
                // In line with the cards, a step in from their edges.
                .frame(maxWidth: width - Spacing.xLarge * 2)
                .padding(.horizontal, Spacing.xxxLarge)
                .padding(.top, Spacing.small)
                .padding(.bottom, isShort ? Spacing.medium : Spacing.xLarge)
        }
    }
}
