//
//  ScreenshotReviewGroupView.swift
//  Atlas
//

import SwiftUI

/// One set in review: a checkbox for the whole group, the locale and
/// display type, "Restore from Oct 12" and the assistant tag when they
/// apply, the image count, then each slot's old → new.
struct ScreenshotReviewGroupView: View {
    let group: ScreenshotPlanGroup
    let viewModel: ReviewPushViewModel
    let primaryLocaleName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if group.movesToLibrary { libraryLine }
            FlowLayout(alignment: .top, spacing: 10, lineSpacing: 10) {
                ForEach(group.items) { item in
                    ScreenshotReviewItemCard(item: item, group: group, viewModel: viewModel, primaryLocaleName: primaryLocaleName)
                }
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Palette.raised)
        .clipShape(RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.banner, style: .continuous)
                .strokeBorder(Palette.separator, lineWidth: 0.5)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("review.shots.group.\(identifier)")
    }

    /// `de-DE.iPhone`, for UI tests; an Apple Watch set of an old size adds
    /// which one it is.
    private var identifier: String {
        let identifier = "\(group.locale.code).\(group.displayType.shortTitle)"
        guard group.replacement != nil, let type = group.watchType else { return identifier }
        return "\(identifier).\(type.rawValue)"
    }

    private var header: some View {
        HStack(spacing: Spacing.small) {
            Toggle(sources: group.items.map(itemBinding), isOn: \.self) {
                EmptyView()
            }
            .toggleStyle(.checkbox)
            .labelsHidden()
            .accessibilityLabel(Text("Include \(group.locale.name) \(group.displayType.title)"))
            .accessibilityIdentifier("review.shots.groupCheck.\(identifier)")
            FlagTile(regionCode: group.locale.regionCode)
            Text(group.locale.name)
                .font(.callout.weight(.semibold))
                .lineLimit(1)
            Text("· \(group.displayType.title)")
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
                .lineLimit(1)
            if let date = group.restoredFrom {
                Pill(text: String(localized: "Restore from \(date.formatted(.dateTime.month(.abbreviated).day()))"))
                    .fixedSize()
            }
            if case let .assistant(client) = group.assistant {
                assistantTag(client)
            }
            Spacer(minLength: Spacing.small)
            if let previews = group.previews {
                Label(previewsTitle(previews), systemImage: "lock")
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .help(String(localized: "Pushing screenshots never changes App Previews."))
            }
            Text(group.countTitle)
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
                .monospacedDigit()
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
        .background(Palette.fill1)
    }

    /// What happens to the screenshots of a set that's still of the old
    /// type: they move to the App Asset Library with the new ones.
    private var libraryLine: some View {
        Text(libraryText)
            .font(.subheadline)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.medium)
            .padding(.top, 10)
            .accessibilityIdentifier("review.shots.library.\(group.locale.code)")
    }

    private var libraryText: String {
        switch group.movedCount {
        case 0:
            String(
                localized: "These go to the App Asset Library. The old ones are deleted once these are on the page.",
                comment: "kind:description · a set of screenshots in Review & Push"
            )
        case 1:
            String(
                localized: "These go to the App Asset Library, and the 1 you keep moves with them. The old copies are deleted after.",
                comment: "kind:description · a set of screenshots in Review & Push"
            )
        default:
            String(
                localized: "These go to the App Asset Library, and the \(group.movedCount) you keep move with them. The old copies are deleted after.",
                comment: "kind:description · a set of screenshots in Review & Push"
            )
        }
    }

    private func itemBinding(_ item: ScreenshotPlanItem) -> Binding<Bool> {
        Binding {
            viewModel.isChecked(item)
        } set: { isOn in
            if isOn != viewModel.isChecked(item) { viewModel.toggle(item) }
        }
    }

    /// "CC Includes Claude Code's proposals".
    private func assistantTag(_ client: String) -> some View {
        HStack(spacing: Spacing.xxSmall) {
            AssistantMonogram(letters: ChangeSource.assistant(client: client).monogram ?? "AI")
            Text("Includes \(client)’s suggestions")
                .font(.subheadline)
                .lineLimit(1)
        }
        .padding(.leading, 3)
        .padding(.trailing, Spacing.xSmall)
        .padding(.vertical, 2)
        .overlay(Capsule().strokeBorder(Palette.separator2, lineWidth: 1))
        .fixedSize()
        .accessibilityElement(children: .combine)
    }

    private func previewsTitle(_ previews: LiveAppPreviewSet) -> String {
        previews.previewCount == 1
            ? String(localized: "1 App Preview stays")
            : String(localized: "\(previews.previewCount) App Previews stay")
    }
}
