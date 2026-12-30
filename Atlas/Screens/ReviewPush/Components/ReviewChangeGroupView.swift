//
//  ReviewChangeGroupView.swift
//  Atlas
//

import SwiftUI

/// A heading ("Subscription Pricing · Lumen Plus Annual · 164 changes"), the
/// price schedule line with Edit…, and the group's rows: what's created
/// ("Create the Polish page") with its fields, then one row per change.
struct ReviewChangeGroupView: View {
    let group: ReviewChangeGroup
    let viewModel: ReviewPushViewModel
    var onEditSchedule: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(group.title)
                    .font(.body.weight(.semibold))
                Spacer()
                Text(group.countText)
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.small + 2)
            .background(Palette.fill1)
            if let note = group.shownNote {
                Divider()
                HStack(spacing: Spacing.small) {
                    Image(systemName: group.noteSymbol)
                        .foregroundStyle(Palette.label2)
                        .accessibilityHidden(true)
                    Text(note)
                        .font(.subheadline)
                        .foregroundStyle(Palette.label2)
                    Spacer()
                    if let onEditSchedule {
                        Button("Edit…", action: onEditSchedule)
                            .buttonStyle(.link)
                            .font(.callout)
                            .accessibilityIdentifier("review.editSchedule")
                    }
                }
                .padding(.horizontal, Spacing.medium)
                .padding(.vertical, Spacing.small)
                if group.section == .subscriptionPricing {
                    PriceChangePreviewLine(changes: group.changes, store: viewModel.pricePreviews, transport: viewModel.push.transport)
                }
            }
            if let appID = group.changes.first?.appID {
                let waiting = viewModel.drafts.items(for: group.changes)
                if !waiting.isEmpty {
                    Divider()
                    DraftSubmissionLine(title: group.title, appID: appID, items: waiting, drafts: viewModel.drafts)
                }
            }
            ForEach(group.creations) { creation in
                Divider()
                ReviewCreationRows(
                    creation: creation,
                    isSelected: viewModel.isSelected(creation),
                    onToggle: { viewModel.toggle(creation) },
                    onDiscard: { viewModel.discard(creation) }
                )
            }
            ForEach(group.plainChanges) { change in
                Divider()
                ReviewChangeRow(
                    change: change,
                    isSelected: viewModel.isSelected(change.id),
                    onToggle: { viewModel.toggle(change.id) },
                    onDiscard: { viewModel.discard(change.id) },
                    onKeepMine: { viewModel.keepMine(change.id) },
                    onUseRemote: { viewModel.useRemote(change.id) },
                    onPickAlternative: { viewModel.resolveAlternative(change.id, keepAlternative: $0) },
                    onSetOption: { viewModel.setOption(change.id, isOn: $0) },
                    onAccept: { viewModel.accept(change.id) },
                    onOpenArtwork: { viewModel.openArtwork(of: change.id) }
                )
            }
        }
        .background(Palette.raised)
        .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: 0.5)
        }
        .accessibilityElement(children: .contain)
    }
}
