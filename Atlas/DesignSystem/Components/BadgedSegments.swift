//
//  BadgedSegments.swift
//  Atlas
//

import SwiftUI

/// A small segmented control whose segments carry a count, which a system
/// picker can't draw: of suggestions in Prices | Retention, of changes that
/// wait in Now | After the Push.
struct BadgedSegments<Value: Hashable>: View {
    let label: String
    let options: [(value: Value, title: String, count: Int)]
    @Binding var selection: Value
    /// The control's identifier; each segment's adds its value:
    /// "pricing.page.retention".
    var identifier: String?
    /// What the counts count.
    var tone = CountBadgeTone.suggestions

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.value) { option in
                Button {
                    selection = option.value
                } label: {
                    HStack(spacing: Spacing.xSmall) {
                        Text(option.title)
                        SuggestionBadge(count: option.count, isSmall: true, tone: tone)
                    }
                    .font(.subheadline.weight(selection == option.value ? .medium : .regular))
                    .padding(.horizontal, 10)
                    .frame(minHeight: 22)
                    .background {
                        if selection == option.value {
                            RoundedRectangle(cornerRadius: Radius.menuRow, style: .continuous)
                                .fill(Palette.raised)
                                .depth(.card)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(accessibilityText(option.title, count: option.count)))
                .accessibilityAddTraits(selection == option.value ? [.isButton, .isSelected] : .isButton)
                .accessibilityIdentifier(identifier.map { "\($0).\(option.value)" } ?? "")
            }
        }
        .padding(2)
        .background(Palette.fill2, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
        .fixedSize()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(label))
        .accessibilityIdentifier(identifier ?? "")
    }

    private func accessibilityText(_ title: String, count: Int) -> String {
        switch count {
        case 0: title
        case _ where tone == .changes:
            String(localized: "\(title), \(count) changes", comment: "kind:accessibility-label · a segment with changes that wait in Review & Push")
        case 1: String(localized: "\(title), 1 suggestion to review")
        default: String(localized: "\(title), \(count) suggestions to review")
        }
    }
}

#Preview {
    @Previewable @State var selection = "a"
    BadgedSegments(label: "View", options: [("a", "Prices", 3), ("b", "Retention", 0)], selection: $selection)
        .padding()
}
