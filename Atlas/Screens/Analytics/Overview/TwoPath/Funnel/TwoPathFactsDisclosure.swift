//
//  TwoPathFactsDisclosure.swift
//  Atlas
//

import SwiftUI

/// A details layer that opens in place (README-DS §9): "How these two
/// numbers are made" on the funnel, "Why?" on "Is this you?". The why
/// line, then each fact as label and value.
struct TwoPathFactsDisclosure: View {
    let title: String
    var why: String?
    let facts: [TwoPathFact]
    var systemImage = "info.circle"
    var identifier: String
    @State var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Button {
                isExpanded.toggle()
            } label: {
                HStack(spacing: Spacing.xxSmall) {
                    Image(systemName: "chevron.right")
                        .imageScale(.small)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .accessibilityHidden(true)
                    Image(systemName: systemImage)
                        .accessibilityHidden(true)
                    Text(title)
                }
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(Text(isExpanded
                    ? String(localized: "Expanded", comment: "kind:accessibility-label")
                    : String(localized: "Collapsed", comment: "kind:accessibility-label")))
            .accessibilityIdentifier("\(identifier).toggle")
            if isExpanded {
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    if let why {
                        Text(why)
                            .atlasTextStyle(.callout)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Spacing.medium, verticalSpacing: Spacing.xxSmall) {
                        ForEach(facts) { fact in
                            GridRow {
                                Text(fact.label)
                                    .atlasTextStyle(.subheadline)
                                    .foregroundStyle(Palette.label2)
                                Text(fact.value)
                                    .atlasTextStyle(.subheadline)
                                    .monospacedDigit()
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                .padding(Spacing.small)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
                .textSelection(.enabled)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(identifier)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
