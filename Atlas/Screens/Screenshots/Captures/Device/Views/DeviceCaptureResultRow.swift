//
//  DeviceCaptureResultRow.swift
//  Atlas
//

import SwiftUI

/// One screenshot Atlas made: the picture, its caption, the file it's from,
/// and Edit Caption… or Write Caption…. Without a caption the capture shows
/// as it is.
struct DeviceCaptureResultRow: View {
    @Bindable var model: DeviceCapturesViewModel
    let item: DeviceCaptureDraft.Item

    var body: some View {
        HStack(spacing: Spacing.medium) {
            DeviceCaptureResultPicture(
                item: item, preview: model.preview(of: item), size: CGSize(width: Metrics.captureResultWidth, height: Metrics.captureResultHeight)
            )
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(item.hasCaption ? item.headline : String(localized: "No caption yet", comment: "kind:status · Import Captures"))
                    .atlasTextStyle(.headline)
                Text(String(localized: "From \(item.file.fileName)", comment: "kind:label · Captures, the file a screenshot is made from"))
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                if !item.hasCaption {
                    Text(String(localized: "Write one, or leave it without text", comment: "kind:label · Captures, a screenshot without a caption"))
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                } else if model.preview(of: item)?.hasCaptionProblem == true {
                    Text(String(localized: "Too long for this template. Make it shorter.", comment: "kind:error · Captures, a caption that doesn’t fit"))
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.warn)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            Button(buttonTitle) { model.captionItem = item }
                .secondaryButton()
                .fixedSize()
                .accessibilityIdentifier("captures.device.caption.\(item.file.fileName)")
        }
        .padding(.vertical, Spacing.xxSmall)
    }

    private var buttonTitle: String {
        item.hasCaption
            ? String(localized: "Edit Caption…", comment: "kind:button · Captures, a screenshot’s caption")
            : String(localized: "Write Caption…", comment: "kind:button · Captures, a screenshot’s caption")
    }
}
