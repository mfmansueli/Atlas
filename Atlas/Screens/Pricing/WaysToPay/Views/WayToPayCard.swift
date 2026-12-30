//
//  WayToPayCard.swift
//  Atlas
//

import SwiftUI

/// The frame both ways to pay share (README-DS §26): its name, one sentence,
/// its state as a pill and what can be done with it, then what it holds.
struct WayToPayCard<Actions: View, Content: View>: View {
    let way: WayToPay
    let detail: String
    var pill: WayToPayPill?
    @ViewBuilder var actions: () -> Actions
    @ViewBuilder var content: () -> Content

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.medium) {
                        texts
                            .frame(minWidth: Metrics.payTitleMinWidth, maxWidth: .infinity, alignment: .leading)
                        controls
                    }
                    VStack(alignment: .leading, spacing: Spacing.small) {
                        texts
                        controls
                    }
                }
                content()
            }
        }
        .accessibilityIdentifier("waysToPay.\(way.rawValue)")
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            Text(way.title)
                .atlasTextStyle(.title3)
                .accessibilityAddTraits(.isHeader)
            Text(detail)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("waysToPay.\(way.rawValue).detail")
        }
    }

    private var controls: some View {
        HStack(spacing: Spacing.small) {
            if let pill {
                Pill(text: pill.text, style: pill.style)
                    .accessibilityLabel(Text("\(way.title): \(pill.text)", comment: "kind:accessibility-label · a way to pay and its state"))
                    .accessibilityIdentifier("waysToPay.\(way.rawValue).state")
            }
            actions()
        }
        .fixedSize()
    }
}
