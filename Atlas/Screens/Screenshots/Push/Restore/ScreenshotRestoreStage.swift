//
//  ScreenshotRestoreStage.swift
//  Atlas
//

import SwiftUI

/// The restore sheet's right side: iPhone 6.9″ | iPad 13″, the kept set on
/// a stage, and what restoring does, or that the locale had none.
struct ScreenshotRestoreStage: View {
    let choice: ScreenshotRestoreChoice
    let backupDate: Date
    @Binding var displayType: ScreenshotDisplayType
    let thumbnails: [String: CGImage]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Picker("Display type", selection: $displayType) {
                ForEach(ScreenshotDisplayType.studio.filter { ($0.isRendered && $0.upcomingRequirement == nil) || !choice.images(on: $0).isEmpty }) { display in
                    Text(display.title).tag(display)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            .accessibilityIdentifier("restore.displayType")
            Text("KEPT ON THIS MAC · \(backupDate.formatted(.dateTime.month(.abbreviated).day().year()))")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.label2)
            stage
            if choice.hasImages {
                Text("Restoring stops re-rendering \(choice.locale.name) until you choose Use Template Again, so the next push keeps these.")
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var stage: some View {
        Group {
            let images = choice.images(on: displayType)
            if images.isEmpty {
                Text(emptyText)
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
                    .padding(Spacing.xLarge)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("restore.none")
            } else {
                FlowLayout(alignment: .top, spacing: Spacing.small, lineSpacing: Spacing.small) {
                    ForEach(images) { image in
                        ScreenshotThumbnail(image: thumbnails[image.id], width: width, aspect: aspect(image), isLoading: true)
                            .accessibilityLabel(Text("Kept screenshot \(image.position + 1)"))
                    }
                }
                .padding(Spacing.medium)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .background(Palette.stage, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("restore.stage")
    }

    private var width: CGFloat { displayType.thumbnailWidth(phone: 70, tablet: 120) }

    private func aspect(_ image: ScreenshotBackupImage) -> CGFloat {
        let size = image.pixelSize ?? image.displayType.portraitPixelSize
        return size.width > 0 ? CGFloat(size.height) / CGFloat(size.width) : 2
    }

    private var emptyText: String {
        guard choice.hasImages else {
            return String(
                localized: "\(choice.locale.name) had none of its own then. To match, leave it out of localized locales; App Store Connect keeps its set.",
                comment: "kind:description · Restore a set"
            )
        }
        return String(localized: "Nothing was kept for \(displayType.title).")
    }
}
