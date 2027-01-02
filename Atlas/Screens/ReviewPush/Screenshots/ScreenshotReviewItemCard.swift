//
//  ScreenshotReviewItemCard.swift
//  Atlas
//

import SwiftUI

/// One slot in a review group: its checkbox and name, discard ("keep
/// what's live"), and the live screenshot → the new one.
struct ScreenshotReviewItemCard: View {
    let item: ScreenshotPlanItem
    let group: ScreenshotPlanGroup
    let viewModel: ReviewPushViewModel
    let primaryLocaleName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: Spacing.xSmall) {
                Toggle(isOn: Binding(get: { viewModel.isChecked(item) }, set: { _ in viewModel.toggle(item) })) {
                    Text(item.slotTitle)
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .lineLimit(1)
                }
                .toggleStyle(.checkbox)
                .accessibilityLabel(Text("Include \(accessibilityTitle)"))
                .accessibilityIdentifier("review.shots.check.\(Self.identifier(item))")
                Spacer(minLength: 0)
                Button {
                    viewModel.discardImage(item)
                } label: {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.bold))
                        .frame(width: 16, height: 16)
                        .contentShape(Circle())
                }
                .buttonStyle(.borderless)
                .foregroundStyle(Palette.label2)
                .background(Palette.fill1, in: Circle())
                .help(String(localized: "Keep the current one", comment: "kind:tooltip · Review & Push, leaves a new screenshot out"))
                .accessibilityLabel(Text("Discard \(accessibilityTitle)"))
                .accessibilityIdentifier("review.shots.discard.\(Self.identifier(item))")
            }
            if item.content == .reorder {
                Text("Puts the set in the order you left it.")
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: max(width * 2 + 20, 90), alignment: .leading)
            } else {
                images
            }
        }
        .padding(Spacing.xSmall)
        .overlay {
            RoundedRectangle(cornerRadius: Radius.field, style: .continuous)
                .strokeBorder(Palette.separator2, lineWidth: 0.5)
        }
        .opacity(viewModel.isChecked(item) ? 1 : 0.55)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("review.shots.item.\(Self.identifier(item))")
    }

    /// The live screenshot → the new one; for a delete, → "Deleted".
    private var images: some View {
        HStack(spacing: Spacing.xxSmall) {
            let old = ScreenshotThumbnail(
                image: viewModel.screenshots.oldImage(for: item), width: width, aspect: aspect,
                placeholder: oldPlaceholder, isLoading: item.old != nil
            )
            if item.old != nil {
                openButton(.live) { old }
                    .accessibilityLabel(Text("In App Store Connect now", comment: "kind:accessibility-label · Review & Push, the screenshot a push replaces"))
            } else {
                old.accessibilityLabel(Text("In App Store Connect now", comment: "kind:accessibility-label · Review & Push, the screenshot a push replaces"))
            }
            Image(systemName: "arrow.right")
                .font(.footnote)
                .foregroundStyle(Palette.label3)
                .accessibilityLabel(Text("becomes"))
            if item.content == .delete {
                ScreenshotThumbnail(image: nil, width: width, aspect: aspect, placeholder: String(localized: "Deleted"), isLoading: false)
                    .accessibilityLabel(Text("Deleted"))
            } else {
                openButton(.new) {
                    ScreenshotThumbnail(
                        image: viewModel.screenshots.newImage(for: item), width: width, aspect: aspect,
                        isLoading: viewModel.screenshots.isRendering(item)
                    )
                }
                .accessibilityLabel(Text("New"))
            }
        }
    }

    /// A thumbnail that opens the set's slots large on `side`.
    private func openButton(_ side: ReviewViewerSide, @ViewBuilder label: () -> some View) -> some View {
        Button {
            viewModel.openScreenshot(item, in: group, side: side, primaryLocaleName: primaryLocaleName)
        } label: {
            label()
        }
        .buttonStyle(.plain)
        .help(String(localized: "Click to see it larger"))
        .accessibilityHint(Text("Shows it larger"))
        .accessibilityIdentifier("review.shots.open.\(Self.identifier(item)).\(side.rawValue)")
    }

    private var width: CGFloat { group.displayType.thumbnailWidth(phone: 34, tablet: 64) }
    private var aspect: CGFloat { ScreenshotThumbnail.aspect(of: item) }

    /// What the old side says when nothing's live in this slot.
    private var oldPlaceholder: String? {
        guard item.old == nil else { return nil }
        return group.showsPrimary ? String(localized: "Uses \(primaryLocaleName)") : String(localized: "None")
    }

    private var accessibilityTitle: String {
        item.title(localeName: group.locale.name)
    }

    /// `ar-SA.iPhone.1`, for UI tests; a delete ends in `.delete` (with the
    /// set when it leaves an Apple Watch one of another size), the new order
    /// is `….order`.
    static func identifier(_ item: ScreenshotPlanItem) -> String {
        let base = "\(item.cell.locale).\(item.cell.displayType.shortTitle)"
        switch item.content {
        case .reorder: return "\(base).order"
        case .delete:
            let delete = "\(base).\(item.cell.slot + 1).delete"
            return item.watchType.map { "\(delete).\($0.rawValue)" } ?? delete
        case .render, .restore, .file: return "\(base).\(item.cell.slot + 1)"
        }
    }
}
