//
//  ReviewCreationRows.swift
//  Atlas
//

import SwiftUI

/// What a push creates, e.g. "Create the Polish page" with "A new App Store
/// language for Lumen Journal, with the text below", then each field it's
/// created with: "Name", "Empty → Lumen — Dziennik", who wrote it. The
/// fields' checkboxes follow the page's: they can't be pushed without it.
/// Prices in 173 countries are one row with their number, which opens.
struct ReviewCreationRows: View {
    let creation: ReviewCreation
    let isSelected: Bool
    let onToggle: () -> Void
    let onDiscard: () -> Void

    @State private var isOpen = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if isOpen || !creation.startsClosed {
                ForEach(creation.fields) { field in
                    Divider()
                    fieldRow(field)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    /// How many there are, and the chevron that lists them.
    @ViewBuilder
    private var fieldCount: some View {
        if creation.startsClosed {
            Pill(text: "\(creation.fields.count)", style: .accent)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("\(creation.fields.count) lines"))
                .accessibilityIdentifier("review.creation.\(creation.id).count")
        }
    }

    @ViewBuilder
    private var chevron: some View {
        if creation.startsClosed {
            PushDisclosureButton(disclosure: PushRowDisclosure(
                isOpen: isOpen, title: creation.title, identifier: "review.creation.\(creation.id).open", toggle: { isOpen.toggle() }
            ))
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                Toggle(isOn: Binding(get: { isSelected }, set: { _ in onToggle() })) {
                    EmptyView()
                }
                .toggleStyle(.checkbox)
                .labelsHidden()
                .disabled(creation.isBlocked)
                .accessibilityLabel(Text("Select \(creation.title)"))
                .accessibilityIdentifier("review.creation.\(creation.id).toggle")
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Spacing.small) {
                        Text(creation.title)
                            .fontWeight(.semibold)
                            .accessibilityIdentifier("review.creation.\(creation.id).title")
                        fieldCount
                    }
                    Text(creation.detail)
                        .font(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .accessibilityIdentifier("review.creation.\(creation.id).detail")
                }
                Spacer(minLength: Spacing.small)
                if let confidence = creation.layers?.confidence { HowSureMeter(confidence: confidence) }
                SourceTag(source: creation.source)
                chevron
                Button(action: onDiscard) {
                    Image(systemName: "xmark")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.borderless)
                .help("Don’t create it, or push its fields")
                .accessibilityLabel(Text("Discard \(creation.title)"))
                .accessibilityIdentifier("review.creation.\(creation.id).discard")
            }
            if let message = creation.blockingMessage {
                Label(message, systemImage: "exclamationmark.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(Palette.err)
                    .padding(.leading, 26)
            }
            if let layers = creation.layers { ReviewChangeLayers(layers: layers) }
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("review.creation.\(creation.id)")
    }

    private func fieldRow(_ field: PendingChangePart) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            // Mirrors the page's checkbox; it can't be changed on its own.
            Toggle(isOn: .constant(isSelected)) {
                EmptyView()
            }
            .toggleStyle(.checkbox)
            .labelsHidden()
            .disabled(true)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(field.title)
                HStack(spacing: Spacing.xSmall) {
                    // "Empty" always shows whole; a long old value gives way.
                    Text(field.oldValue.isEmpty ? String(localized: "Empty") : field.oldValue)
                        .layoutPriority(field.oldValue.isEmpty ? 1 : -1)
                    Image(systemName: "arrow.right")
                        .font(.footnote)
                        .accessibilityLabel(Text("to"))
                    Text(field.newValue.isEmpty ? String(localized: "Empty") : field.newValue)
                }
                .lineLimit(1)
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
            }
            Spacer(minLength: Spacing.small)
            SourceTag(source: field.source)
                // Lines up with the page's tag, past its buttons.
                .padding(.trailing, creation.startsClosed ? 22 + Metrics.pushChevron + Spacing.small : 22)
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("review.creation.\(creation.id).\(field.id)")
    }
}

#Preview {
    let creation = PendingCreation(
        id: "storePage.1.pl",
        title: "Create the Polish page",
        detail: "A new App Store language for Lumen Journal, with the text below",
        source: .builtInSuggestion,
        fields: [
            PendingChangePart(id: "subtitle", title: "Subtitle", oldValue: "", newValue: "Dziennik nastroju", source: .assistant(client: "Claude Code")),
            PendingChangePart(id: "keywords", title: "Keywords", oldValue: "", newValue: "dziennik,nastrój", source: .assistant(client: "Claude Code")),
        ]
    )
    var change = PendingChange(
        id: "storePage.1.version.v1.pl.new",
        appID: "1",
        section: .storePage,
        group: "Store Page · Polish (new)",
        title: "Polish · New locale · 2 fields",
        oldValue: "",
        newValue: "",
        source: .builtInSuggestion,
        requests: []
    )
    change.creation = creation
    return ReviewCreationRows(
        creation: ReviewCreation.group([change])[0],
        isSelected: true,
        onToggle: {},
        onDiscard: {}
    )
    .frame(width: 760)
}
