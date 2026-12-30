//
//  PriceChangePreviewLine.swift
//  Atlas
//

import SwiftUI

/// What a subscription's waiting prices do to the people subscribed now, as
/// Apple's preview says, under the group's schedule line. It's read when the
/// group shows, and there's no line until Apple answers.
struct PriceChangePreviewLine: View {
    let changes: [PendingChange]
    let store: PriceChangePreviewStore
    let transport: (any PushTransport)?

    var body: some View {
        let proposals = PriceChangeProposal.proposals(in: changes, today: .now)
        VStack(spacing: 0) {
            if let line = store.line(for: proposals, keepsCurrentPrice: keepsCurrentPrice) {
                HStack(spacing: Spacing.small) {
                    // As wide as the schedule line's icon, so the texts align.
                    Image(systemName: "calendar")
                        .hidden()
                        .overlay { Image(systemName: "person.2").foregroundStyle(Palette.label2) }
                        .accessibilityHidden(true)
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, Spacing.medium)
                .padding(.bottom, Spacing.small)
                .help(Text("Apple’s preview of these prices. Nothing changes until you push.", comment: "kind:tooltip · Price group in Review & Push"))
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("review.pricePreview")
            }
        }
        .task(id: proposals) {
            guard !proposals.isEmpty else { return }
            await store.load(proposals, via: transport)
        }
    }

    private var keepsCurrentPrice: Bool {
        changes.lazy.filter(\.isPriceChange).compactMap(PriceSchedule.init(change:)).first?.preservesCurrentPrice ?? true
    }
}
