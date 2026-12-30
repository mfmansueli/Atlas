//
//  AppTagsCard.swift
//  Atlas
//

import SwiftUI

/// "Tags on Lumen": one row per tag, the ones with a suggestion first, and
/// what can change them.
struct AppTagsCard: View {
    let viewModel: AppInformationViewModel

    var body: some View {
        let rows = viewModel.tagRows
        Card {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    Text("Tags on \(viewModel.app.name)", comment: "kind:section-title · App Tags, the app's name")
                        .atlasTextStyle(.title3)
                        .foregroundStyle(Palette.label)
                        .accessibilityAddTraits(.isHeader)
                    Text("Apple writes them from your English (U.S.) texts. You can’t add one, only hide it.", comment: "kind:description · App Tags")
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                }
                .fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(rows) { tag in
                        if tag.id != rows.first?.id { Divider() }
                        AppTagRow(viewModel: viewModel, tag: tag)
                    }
                }
                // The last tag's note says enough.
                if !rows.contains(where: viewModel.isLastShown) {
                    Text("Apple can change them when your texts change.", comment: "kind:footnote · App Tags")
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityIdentifier("appTags.list")
    }
}
