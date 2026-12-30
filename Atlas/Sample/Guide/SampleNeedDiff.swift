//
//  SampleNeedDiff.swift
//  Atlas
//

import SwiftUI

/// The example of Change the App…: five lines added to one of Lumen's
/// files. Code, so it isn't translated.
struct SampleNeedDiff: View {
    private static let file = "LumenApp.swift"
    private static let kept = "  .task {"
    private static let added = [
        "    for await intent in PurchaseIntent.intents {",
        "      try? await store.buy(intent.product)",
        "    }",
        "  }",
        "  .environment(store)",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(verbatim: Self.file)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: "+\(Self.added.count)")
                    .foregroundStyle(Palette.ok)
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.small)
            Divider()
            VStack(alignment: .leading, spacing: 0) {
                line(Self.kept, mark: " ")
                ForEach(Self.added, id: \.self) { text in
                    line(text, mark: "+")
                        .background(Palette.okTint, in: Rectangle())
                }
            }
            .padding(.vertical, Spacing.xSmall)
        }
        .atlasTextStyle(.callout)
        .monospaced()
        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(Palette.separator2, lineWidth: 0.5)
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("LumenApp.swift, 5 lines added", comment: "kind:accessibility-label · an example of a change to the app's code"))
    }

    private func line(_ text: String, mark: String) -> some View {
        Text(verbatim: "\(mark)\(text)")
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, 2)
    }
}

#Preview {
    SampleNeedDiff()
        .frame(width: 512)
        .padding()
}
