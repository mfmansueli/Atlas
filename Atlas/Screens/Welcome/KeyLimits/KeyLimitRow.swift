//
//  KeyLimitRow.swift
//  Atlas
//

import SwiftUI

/// One line of what an own key does (a green check) or doesn't (a grey
/// minus: not an error, so never red).
struct KeyLimitRow: View {
    let limit: KeyLimit

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Image(systemName: limit.works ? "checkmark" : "minus")
                .atlasTextStyle(.footnote)
                .fontWeight(.bold)
                .foregroundStyle(limit.works ? Palette.ok : Palette.label2)
                .frame(width: Metrics.symbolColumn, height: Metrics.symbolColumn)
                .background(limit.works ? Palette.okTint : Palette.fill2, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(limit.title)
                    .atlasTextStyle(.headline)
                Text(limit.detail)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(spoken))
    }

    private var spoken: String {
        limit.works
            ? String(localized: "Works: \(limit.title). \(limit.detail)", comment: "kind:other · VoiceOver, what your own key does")
            : String(localized: "Doesn’t work: \(limit.title). \(limit.detail)", comment: "kind:other · VoiceOver, what your own key can’t read")
    }
}
