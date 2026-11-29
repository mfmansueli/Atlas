//
//  FoundFileCard.swift
//  Atlas
//

import SwiftUI

/// A file Atlas found for you, offered in one click (README-DS §18.8,
/// board 102): “Found AuthKey_ABC123.p8 in Downloads · Use It”. A fill-1
/// card with the state's symbol on a raised tile, the title in Headline and
/// a hint in Callout label2, then the actions the caller gives (Primary
/// Use It and Plain Choose Another…; Change once used). Once the file is
/// in use the card turns okSurface. While it's checked a grey spinner
/// turns, and stands still under Reduce Motion, where the title says what
/// happens.
struct FoundFileCard<Actions: View>: View {
    let state: FoundFileState
    let title: String
    var hint: String?
    @ViewBuilder let actions: () -> Actions

    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(state: FoundFileState, title: String, hint: String? = nil, @ViewBuilder actions: @escaping () -> Actions) {
        self.state = state
        self.title = title
        self.hint = hint
        self.actions = actions
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        HStack(spacing: Spacing.medium) {
            tile
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(title)
                    .atlasTextStyle(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("foundFile.title")
                if let hint {
                    Text(hint)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("foundFile.hint")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if state == .checking {
                checkingMark
            }
            HStack(spacing: Spacing.small) {
                actions()
            }
            .fixedSize()
        }
        .padding(.horizontal, Spacing.medium + Spacing.tiny)
        .padding(.vertical, Spacing.medium)
        .background(state.isDone ? Palette.okTint : Palette.fill1, in: shape)
        .overlay(shape.strokeBorder(edge, lineWidth: state.isDone || contrast == .increased ? 1 : 0.5))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("foundFile.card")
    }

    private var tile: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.field, style: .continuous)
        return Image(systemName: state.systemImage)
            .font(.system(size: Metrics.foundFileSymbol))
            .foregroundStyle(state.isDone ? Palette.ok : Palette.label2)
            .frame(width: Metrics.foundFileTile, height: Metrics.foundFileTile)
            .background(Palette.raised, in: shape)
            .overlay(shape.strokeBorder(Palette.separator, lineWidth: 0.5))
            .accessibilityHidden(true)
    }

    /// The grey spinner while the file is checked; still, as a clock,
    /// under Reduce Motion.
    @ViewBuilder
    private var checkingMark: some View {
        if reduceMotion {
            Image(systemName: "clock")
                .foregroundStyle(Palette.label2)
                .accessibilityHidden(true)
        } else {
            ProgressView()
                .controlSize(.small)
                .accessibilityHidden(true)
        }
    }

    private var edge: Color {
        if state.isDone { return Palette.okEdge }
        return contrast == .increased ? Palette.separator2 : Palette.separator
    }
}

#Preview {
    VStack(spacing: Spacing.medium) {
        FoundFileCard(state: .found, title: "Found AuthKey_ABC123.p8 in Downloads", hint: "Key ID ABC123 · downloaded today at 10:12") {
            Button("Choose Another…") {}.plainButton()
            Button("Use It") {}.buttonStyle(.borderedProminent)
        }
        FoundFileCard(
            state: .used, title: "AuthKey_ABC123.p8 · Key ID ABC123", hint: "Copied into Atlas’s keychain. You can delete the download."
        ) {
            Button("Change") {}.plainButton()
        }
        FoundFileCard(state: .checking, title: "Checking the key with Apple…", hint: "Reading which apps it can see") {
            EmptyView()
        }
        FoundFileCard(
            state: .missing, title: "No key file in Downloads", hint: "Make one in Users and Access → Integrations, then come back."
        ) {
            Button("Choose File…") {}.secondaryButton()
        }
    }
    .padding()
    .frame(width: 640)
}
