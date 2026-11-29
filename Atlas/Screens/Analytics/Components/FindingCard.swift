//
//  FindingCard.swift
//  Atlas
//

import SwiftUI

/// One finding: who saw it, what was seen, the numbers behind it, how sure
/// it is, and one place to act.
struct FindingCard: View {
    let finding: AnalyticsFinding
    var isNew = false
    /// "A change is waiting in Review & Push, top right": the toolbar's
    /// button is the only push (board 57).
    var state: String?
    let onDismiss: () -> Void
    let onSecondAction: () -> Void
    let onAction: () -> Void

    var body: some View {
        Card(padding: Spacing.medium) {
            HStack(spacing: Spacing.small) {
                FindingSourceMark(source: finding.source)
                Pill(text: finding.area.title, style: .outline)
                if isNew { Pill(text: String(localized: "New"), style: .accent) }
                Spacer(minLength: Spacing.small)
                Pill(text: finding.sureness.word)
                    .help(finding.surenessDetail)
            }
            Text(finding.title)
                .atlasTextStyle(.headline)
                .fixedSize(horizontal: false, vertical: true)
            Text(finding.why)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
            if !finding.numbers.isEmpty {
                FlowLayout(spacing: Spacing.small) {
                    ForEach(finding.numbers, id: \.self) { number in
                        VStack(alignment: .leading, spacing: Spacing.tiny) {
                            Text(number.label).atlasTextStyle(.subheadline).foregroundStyle(Palette.label2)
                            Text(number.value).atlasTextStyle(.callout).fontWeight(.semibold).monospacedDigit()
                            if let note = number.note, !note.isEmpty {
                                Text(note).atlasTextStyle(.subheadline).foregroundStyle(Palette.label2).monospacedDigit()
                            }
                        }
                        .padding(.horizontal, Spacing.small)
                        .padding(.vertical, Spacing.xSmall)
                        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            Text("How sure: \(finding.surenessDetail)")
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
            if let read = finding.read, !read.isEmpty {
                Text("Read: \(read.joined(separator: " · "))")
                    .atlasTextStyle(.subheadline)
                    .monospaced()
                    .foregroundStyle(Palette.label2)
                    .lineLimit(2)
                    .accessibilityIdentifier("analytics.finding.read.\(finding.id)")
            }
            if let state {
                HStack(spacing: Spacing.small) {
                    Text(state).atlasTextStyle(.callout)
                    Spacer(minLength: Spacing.small)
                }
                .padding(.horizontal, Spacing.small)
                .padding(.vertical, Spacing.xSmall)
                .background(Palette.accentTint, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
            }
            HStack(spacing: Spacing.small) {
                Spacer()
                Button("Dismiss", action: onDismiss)
                if let second = finding.secondAction {
                    Button(second.title, action: onSecondAction)
                }
                if finding.action == .appCode {
                    // Starting the assistant from a page: secondary, sparkles, purple (board 100).
                    Button(action: onAction) { AIStartLabel(finding.action.title) }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("analytics.finding.action")
                } else {
                    Button(finding.action.title, action: onAction)
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("analytics.finding.action")
                }
            }
            .controlSize(.regular)
            if let details = finding.details { SuggestionDetailsDisclosure(details: details) }
        }
        .accessibilityIdentifier("analytics.finding.\(finding.id)")
    }
}
