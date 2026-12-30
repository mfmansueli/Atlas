//
//  SuggestionWriterRow.swift
//  Atlas
//

import SwiftUI

/// One choice of who writes the suggestions (README-DS §27.1): a radio
/// button with the writer, its state and what it means, a line saying why
/// it can't be chosen or isn't ready, and what goes at the trailing edge or
/// under it. The same row in the first run's second step and in Settings →
/// AI Assistants.
struct SuggestionWriterRow<Trailing: View, Content: View>: View {
    let writer: SuggestionWriter
    let isSelected: Bool
    var badge: String?
    /// Green: found, connected, ready. Grey while it isn't.
    var badgeIsGood = true
    /// Settings puts the pill at the trailing edge, in line with the
    /// assistants' below.
    var badgeTrails = false
    var isEnabled = true
    /// "Apple Intelligence is off on this Mac."
    var line: String?
    var lineIsWarning = false
    /// "settings.source" or "setup.writer".
    let identifier: String
    let onSelect: () -> Void
    @ViewBuilder var trailing: () -> Trailing
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(spacing: Spacing.medium) {
                Button(action: onSelect) { label }
                    .buttonStyle(ChoiceRowButtonStyle())
                    .disabled(!isEnabled)
                    .accessibilityLabel(Text(spokenTitle))
                    .accessibilityHint(Text([writer.detail, line].compactMap(\.self).joined(separator: " ")))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier("\(identifier).\(writer.rawValue)")
                trailing()
            }
            content()
                .padding(.leading, Self.textInset)
        }
    }

    /// Where the title starts, for what goes under it.
    private static var textInset: CGFloat { Metrics.symbolColumn + Spacing.small }

    /// "Your assistant, Claude Code found".
    private var spokenTitle: String {
        [writer.title, badge].compactMap(\.self).joined(separator: ", ")
    }

    private var label: some View {
        // Settings keeps the button with the title, in line with its pill.
        HStack(alignment: badgeTrails ? .firstTextBaseline : .center, spacing: Spacing.small) {
            Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                .foregroundStyle(isSelected ? Palette.accent : isEnabled ? Palette.label2 : Palette.label3)
                .imageScale(.large)
                .frame(width: Metrics.symbolColumn)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                HStack(spacing: Spacing.xSmall) {
                    Text(writer.title)
                        .atlasTextStyle(.headline)
                        .foregroundStyle(isEnabled ? Palette.label : Palette.label2)
                    if badgeTrails { Spacer(minLength: Spacing.small) }
                    if let badge {
                        Pill(text: badge, style: badgeIsGood ? .ok : .neutral)
                            .accessibilityIdentifier("\(identifier).badge.\(writer.rawValue)")
                    }
                }
                Text(writer.detail)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(isEnabled ? Palette.label2 : Palette.label3)
                    .fixedSize(horizontal: false, vertical: true)
                if let line {
                    Text(line)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(lineIsWarning ? Palette.warn : Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("\(identifier).line.\(writer.rawValue)")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

extension SuggestionWriterRow where Trailing == EmptyView, Content == EmptyView {
    init(writer: SuggestionWriter, isSelected: Bool, badge: String? = nil, identifier: String, onSelect: @escaping () -> Void) {
        self.init(writer: writer, isSelected: isSelected, badge: badge, identifier: identifier, onSelect: onSelect) {
            EmptyView()
        } content: {
            EmptyView()
        }
    }
}
