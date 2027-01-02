//
//  PageTestVersionCard.swift
//  Atlas
//

import SwiftUI

/// One version of the page: its name and share, its icon and first three
/// screenshots, what's new, what's wrong, and its buttons. VoiceOver reads
/// it as one sentence, then the buttons.
struct PageTestVersionCard<Actions: View>: View {
    let card: PageTestCard
    let model: PageTestModel
    let isCompact: Bool
    @ViewBuilder var actions: () -> Actions

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Metrics.pageTestCardRadius, style: .continuous) }

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.pageTestCardSpacing) {
            VStack(alignment: .leading, spacing: Metrics.pageTestCardSpacing) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                    Text(card.title)
                        .atlasTextStyle(.headline)
                    Spacer(minLength: 0)
                    Text(PageTestShare.text(card.share))
                        .atlasTextStyle(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(Palette.label2)
                }
                pictures
                Text(card.caption)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                if let problem = card.problem {
                    Text(problem)
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.err)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            // Else it reaches as far as the pictures before they're cut,
            // over the buttons below.
            .contentShape(.accessibility, Rectangle())
            .accessibilityLabel(Text(card.spoken))
            .accessibilityIdentifier("pageTest.card.\(card.id)")
            Spacer(minLength: 0)
            WrappingRow(spacing: Spacing.xSmall, lineSpacing: Spacing.xSmall) { actions() }
        }
        .padding(Metrics.pageTestCardPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Palette.raised, in: shape)
        .cardOutline(cornerRadius: Metrics.pageTestCardRadius)
        .overlay {
            if card.problem != nil { shape.strokeBorder(Palette.errMark, lineWidth: Metrics.pageTestProblemEdge) }
        }
        .accessibilityElement(children: .contain)
    }

    private var pictures: some View {
        HStack(alignment: .top, spacing: Spacing.xSmall) {
            PageTestIconImage(icon: card.icon, model: model, side: Metrics.pageTestIconSide)
            ForEach(0..<PageTestCard.shownShots, id: \.self) { index in
                PageTestShotImage(
                    shot: card.shots.indices.contains(index) ? card.shots[index] : nil, model: model,
                    height: isCompact ? Metrics.pageTestShotCompactHeight : Metrics.pageTestShotHeight
                )
            }
        }
    }
}
