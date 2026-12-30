//
//  AppTagRow.swift
//  Atlas
//

import SwiftUI

/// One tag: its name, "Shown" or "Hidden" in words and a switch, with
/// "Not pushed" while the change waits in Review & Push. The only tag still
/// shown keeps its switch on and locked and says why. A suggestion goes
/// under the name, in its column.
struct AppTagRow: View {
    let viewModel: AppInformationViewModel
    let tag: AppTag

    var body: some View {
        HStack(alignment: viewModel.hasSuggestionRow(tag) ? .top : .center, spacing: Metrics.appTagRowGap) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                HStack(spacing: Spacing.small) {
                    // Apple's own word, in English everywhere.
                    Text(verbatim: tag.name)
                        .atlasTextStyle(.headline)
                        .foregroundStyle(Palette.label)
                        .fixedSize(horizontal: false, vertical: true)
                    if viewModel.isTagPending(tag) {
                        Pill(text: String(localized: "Not pushed", comment: "kind:status"), style: .accent)
                            .fixedSize()
                            .accessibilityIdentifier("appTags.notPushed.\(tag.id)")
                    }
                }
                if isLast {
                    Text("This one stays. With no tags, \(viewModel.app.name) can be harder to find.", comment: "kind:description · App Tags, the only tag still shown")
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("appTags.last")
                }
                AppInformationFieldSuggestions(viewModel: viewModel, slot: .appTag(tag.name), isInset: false)
                    .padding(.top, Spacing.xxSmall)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: Metrics.appTagRowGap) {
                Text(AppTagCopy.state(isShown: tag.isShown))
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    // The switch says it.
                    .accessibilityHidden(true)
                Toggle(isOn: Binding { tag.isShown } set: { viewModel.setTag(tag, shown: $0) }) {
                    Text(verbatim: tag.name)
                }
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
                .disabled(isLast)
                .accessibilityLabel(Text(AppTagCopy.accessibilityText(tag, isLast: isLast)))
                .accessibilityIdentifier("appTags.switch.\(tag.id)")
            }
            .fixedSize()
        }
        .padding(.vertical, Metrics.appTagRowPadding)
        .frame(minHeight: Metrics.appTagRowMinHeight)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("appTags.row.\(tag.id)")
    }

    private var isLast: Bool { viewModel.isLastShown(tag) }
}
