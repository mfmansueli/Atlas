//
//  ReviewerFileRow.swift
//  Atlas
//

import SwiftUI

/// One file for the reviewer: its name, size and where it is, with Remove,
/// or Keep while its removal isn't pushed.
struct ReviewerFileRow: View {
    let item: ReviewerFileItem
    let onRemove: () -> Void
    let onKeep: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.medium) {
            Image(systemName: ReviewerFileType.symbol(for: item.fileName))
                .foregroundStyle(Palette.label2)
                .frame(width: Spacing.xLarge)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: Spacing.xSmall) {
                    Text(item.fileName)
                        .strikethrough(item.isLeaving)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .help(item.fileName)
                    if item.isPending {
                        UnsavedDot()
                            .accessibilityHidden(true)
                    }
                }
                Text(item.detail)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(item.hasFailed ? Palette.err : Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "\(item.fileName), \(item.detail)"))
            .accessibilityIdentifier("\(identifier).name")
            Spacer(minLength: Spacing.medium)
            if item.isLeaving {
                Button(String(localized: "Keep", comment: "kind:button · App Review, a file whose removal isn’t pushed"), action: onKeep)
                    .accessibilityLabel(Text("Keep \(item.fileName)", comment: "kind:accessibility · App Review, a file for the reviewer"))
                    .accessibilityIdentifier("\(identifier).keep")
            } else {
                Button(String(localized: "Remove", comment: "kind:button · App Review, a file for the reviewer"), action: onRemove)
                    .accessibilityLabel(Text("Remove \(item.fileName)", comment: "kind:accessibility · App Review, a file for the reviewer"))
                    .accessibilityIdentifier("\(identifier).remove")
            }
        }
        .padding(.horizontal, Spacing.medium + 2)
        .padding(.vertical, Spacing.small + 1)
        .frame(minHeight: 40)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    private var identifier: String { "\(ReviewerFilesSection.identifier).\(item.fileName)" }
}
