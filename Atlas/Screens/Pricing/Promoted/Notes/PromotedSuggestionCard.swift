//
//  PromotedSuggestionCard.swift
//  Atlas
//

import SwiftUI

/// An assistant's proposal for the promoted purchases: one to add, a
/// picture, one to stop or a new order. Accept puts it in Review & Push.
struct PromotedSuggestionCard: View {
    let proposal: PendingChange
    let model: PromotedPurchasesModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isSettling = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(alignment: .top, spacing: Spacing.medium) {
                if let picture = PromotedPurchaseChangeBuilder.picture(in: proposal) {
                    PromotedPictureView(source: .file(URL(filePath: picture.path)))
                }
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    HStack(spacing: Spacing.xSmall) {
                        Image(systemName: "sparkle")
                            .imageScale(.small)
                            .foregroundStyle(Palette.ai)
                            .accessibilityHidden(true)
                        Text(title)
                            .atlasTextStyle(.headline)
                            .lineLimit(2)
                        Spacer(minLength: Spacing.small)
                        if case let .assistant(client) = proposal.source { SuggestionSourceTag(source: .assistant(client: client)) }
                        if let confidence = proposal.layers?.confidence { HowSureMeter(confidence: confidence) }
                    }
                    if let why {
                        Text(why)
                            .atlasTextStyle(.callout)
                            .foregroundStyle(Palette.label2)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("pricing.promoted.suggestion.why")
                    }
                }
            }
            HStack(spacing: Spacing.small) {
                Text(problem ?? String(localized: "Nothing is sent until you push.", comment: "kind:footnote"))
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(String(localized: "Dismiss", comment: "kind:button")) {
                    AIDecided.dismiss(reduceMotion: reduceMotion) { model.dismiss(proposal) }
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .accessibilityIdentifier("pricing.promoted.suggestion.dismiss")
                Button(String(localized: "Accept", comment: "kind:button"), action: accept)
                    .rowActionButton()
                    .disabled(problem != nil)
                    .accessibilityIdentifier("pricing.promoted.suggestion.accept")
            }
            if let details = proposal.layers?.details, !details.isEmpty { SuggestionDetailsDisclosure(details: details) }
        }
        .padding(Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .suggestionSurface(isSettling: isSettling, arrivalKey: proposal.id + proposal.newValue, arrivedAt: proposal.createdAt)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Suggestion: \(title)", comment: "kind:accessibility-label"))
        .accessibilityIdentifier("pricing.promoted.suggestion")
    }

    private var title: String { proposal.creation?.title ?? proposal.title }
    private var why: String? { proposal.creation?.detail }
    private var problem: String? { model.acceptProblem(proposal) }

    private func accept() {
        AIDecided.accept(reduceMotion: reduceMotion) { isSettling = true } commit: { model.accept(proposal) }
    }
}
