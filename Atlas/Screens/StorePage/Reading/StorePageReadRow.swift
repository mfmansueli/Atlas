//
//  StorePageReadRow.swift
//  Atlas
//

import SwiftUI

/// One text to read: its name and the whole text under it, in the
/// language's direction. "Not filled in" when it's empty.
struct StorePageReadRow<Accessory: View>: View {
    let text: StorePageReadText
    /// At the end of the name's line: Edit Now on Promotional Text.
    @ViewBuilder var accessory: () -> Accessory

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.readTextSpacing) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                Text(text.field.title)
                    .atlasTextStyle(.headline)
                    .foregroundStyle(Palette.label)
                if let note = text.note {
                    Text(note)
                        .atlasTextStyle(.footnote)
                        .foregroundStyle(Palette.label2)
                }
                Spacer(minLength: 0)
                accessory()
            }
            value
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storePage.text.\(text.field.rawValue)")
    }

    private var value: some View {
        Group {
            if text.isEmpty {
                Text("Not filled in", comment: "kind:status · Store Page, a text to read that’s empty")
                    .foregroundStyle(Palette.label3)
            } else {
                Text(verbatim: text.text)
                    .foregroundStyle(Palette.label)
            }
        }
        .atlasTextStyle(text.field == .name && !text.isEmpty ? .title3 : .body)
        .textSelection(.enabled)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.layoutDirection, text.isRightToLeft ? .rightToLeft : .leftToRight)
        .accessibilityIdentifier("storePage.text.\(text.field.rawValue).value")
    }
}

#Preview {
    Card {
        StorePageReadRow(text: StorePageReadText(field: .name, text: "Lumen: Diary & Journal", language: .englishUS)) { EmptyView() }
        Divider()
        StorePageReadRow(text: StorePageReadText(field: .whatsNew, text: "", versionString: "1.3", language: .englishUS)) { EmptyView() }
    }
    .padding()
    .frame(width: 520)
}
