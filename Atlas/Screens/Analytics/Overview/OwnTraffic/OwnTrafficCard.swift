//
//  OwnTrafficCard.swift
//  Atlas
//

import SwiftUI

/// OwnTrafficCard (README-DS §18.2, board 96): "Is this you?", a built-in
/// suggestion on the AI surface that a territory's traffic is the
/// developer's own or a tester's. Title, source Built-in and how sure;
/// why with the numbers; Why? opens the evidence; Leave Italy Out (row
/// action, tinted) and It's Real Traffic (secondary).
struct OwnTrafficCard: View {
    let suspect: OwnTrafficSuspect
    var showsDetails = false
    let onLeaveOut: () -> Void
    let onKeepIn: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(spacing: Spacing.xSmall) {
                Image(systemName: "questionmark.circle")
                    .foregroundStyle(Palette.ai)
                    .accessibilityHidden(true)
                Text(OwnTrafficSuspect.cardTitle)
                    .atlasTextStyle(.headline)
                    .accessibilityAddTraits(.isHeader)
                Pill(text: String(localized: "Suggested", comment: "kind:pill"), style: .machineTranslated)
                Spacer(minLength: 0)
            }
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                Image(systemName: "flag")
                    .foregroundStyle(Palette.ai)
                    .frame(width: Metrics.loopLeadSize)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    FlowLayout(spacing: Spacing.xSmall) {
                        Text(suspect.title)
                            .atlasTextStyle(.headline)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("analytics.ownTraffic.title")
                        SuggestionSourceTag(source: .builtIn)
                        HowSureMeter(confidence: suspect.sureness)
                    }
                    Text(suspect.why)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("analytics.ownTraffic.why")
                    TwoPathFactsDisclosure(
                        title: String(localized: "Why?", comment: "kind:button · Plain"),
                        facts: suspect.details,
                        systemImage: "questionmark.circle",
                        identifier: "analytics.ownTraffic.details",
                        isExpanded: showsDetails
                    )
                    HStack(spacing: Spacing.small) {
                        Button(suspect.leaveOutTitle, action: onLeaveOut)
                            .rowActionButton()
                            .accessibilityIdentifier("analytics.ownTraffic.leaveOut")
                        Button(OwnTrafficSuspect.realTrafficTitle, action: onKeepIn)
                            .secondaryButton()
                            .accessibilityIdentifier("analytics.ownTraffic.keepIn")
                    }
                }
            }
        }
        .padding(Spacing.large)
        .frame(maxWidth: .infinity, alignment: .leading)
        .suggestionSurface(isSettling: false, arrivalKey: "ownTraffic.\(suspect.territory)", arrivedAt: nil, cornerRadius: Radius.card)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(suspect.spoken))
        .accessibilityIdentifier("analytics.ownTraffic")
    }
}
