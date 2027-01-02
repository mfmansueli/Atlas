//
//  MakeRoomSheet.swift
//  Atlas
//

import SwiftUI

/// "Make room for “entries”" (README-DS §36): the person's words with the
/// lowest score and what each one frees. Swap Words takes the chosen one out
/// and adds the idea, as one change.
struct MakeRoomSheet: View {
    let viewModel: IdeasViewModel
    /// The idea's words: one, or the ones a phrase needs.
    let words: [String]

    @State private var chosen: RoomChoice.ID?
    @Environment(\.dismiss) private var dismiss

    private var choices: [RoomChoice] { viewModel.choices(for: words) }

    /// The one picked, else the first.
    private var choice: RoomChoice? { choices.first { $0.id == chosen } ?? choices.first }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text("Make room for \(WordSwap.quoted(words))", comment: "kind:title · Make Room, one word or more in quotes")
                        .atlasTextStyle(.title2)
                        .accessibilityAddTraits(.isHeader)
                    Text(viewModel.roomText(for: words))
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .accessibilityIdentifier("words.room.text")
                }
                .fixedSize(horizontal: false, vertical: true)
                rows
            }
            .padding(Spacing.xLarge)
            Divider()
            footer
        }
        .frame(width: Metrics.makeRoomWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("words.room")
    }

    private var rows: some View {
        let choices = choices, choice = choice
        return VStack(spacing: 0) {
            ForEach(Array(choices.enumerated()), id: \.element.id) { index, item in
                if index > 0 { Divider() }
                RadioRow(title: item.word, detail: item.detail, isSelected: item.id == choice?.id) { chosen = item.id }
                    .padding(.vertical, Metrics.categoryRowPadding)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(item.speech(position: index + 1, of: choices.count, isChosen: item.id == choice?.id)))
                    .accessibilityAddTraits(item.id == choice?.id ? [.isButton, .isSelected] : .isButton)
                    .accessibilityAction { chosen = item.id }
                    .accessibilityIdentifier("words.room.\(item.id)")
            }
        }
        .contentShape(.focusEffect, RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
        .focusable(interactions: .activate)
        .onMoveCommand { direction in
            switch direction {
            case .up: choose(by: -1)
            case .down: choose(by: 1)
            default: break
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Words to take out", comment: "kind:accessibility-label · Make Room, the list"))
        .accessibilityIdentifier("words.room.list")
    }

    private func choose(by offset: Int) {
        let ids = choices.map(\.id)
        guard let current = choice?.id, let index = ids.firstIndex(of: current) else { return }
        chosen = ids[min(max(index + offset, 0), ids.count - 1)]
    }

    private var footer: some View {
        HStack(spacing: Spacing.small) {
            if let choice {
                Text(choice.fitText)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(choice.fits ? Palette.label2 : Palette.err)
                    .monospacedDigit()
                    .accessibilityIdentifier("words.room.fit")
            }
            Spacer()
            Button("Cancel", role: .cancel) { dismiss() }
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("words.room.cancel")
            Button {
                if let choice { viewModel.swap(choice, for: words) }
            } label: {
                Text("Swap Words", comment: "kind:button · Make Room, one word for another")
            }
            .primaryButton(isDefault: true)
            .disabled(choice?.fits != true || !viewModel.words.canEdit)
            .accessibilityIdentifier("words.room.swap")
        }
        .buttonBorderShape(.capsule)
        .padding(Spacing.large)
    }
}
