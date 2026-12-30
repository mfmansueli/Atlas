//
//  PromotedPictureRunView.swift
//  Atlas
//

import SwiftUI

/// Make the Picture… in a sheet: how far the assistant is, its pictures to
/// choose from, or that none arrived. Purple says who made them; the
/// chosen one has a blue edge.
struct PromotedPictureRunView: View {
    let run: PromotedPictureRun
    let chosen: PromotedPictureFile?
    let onPick: (PromotedPictureProposal) -> Void
    let onForget: () -> Void
    var folder: PromotedPictureFolder = .shared

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(spacing: Spacing.xSmall) {
                Image(systemName: run.step == .failed ? StatusSymbol.needsYou.symbol : "sparkle")
                    .foregroundStyle(run.step == .failed ? Palette.warn : Palette.ai)
                    .accessibilityHidden(true)
                Text(title)
                    .atlasTextStyle(.headline)
                    .lineLimit(2)
                Spacer(minLength: Spacing.small)
                Button(run.step == .making
                    ? String(localized: "Stop Waiting", comment: "kind:button · Make the Picture…")
                    : String(localized: "Dismiss", comment: "kind:button"), action: onForget)
                    .plainButton()
                    .accessibilityIdentifier("pricing.promoted.run.forget")
            }
            if run.step == .making {
                AIProgressBar(value: Double(run.pictures.count) / Double(PromotedPictureRun.expectedCount))
                    .accessibilityHidden(true)
            }
            if !run.pictures.isEmpty {
                HStack(alignment: .top, spacing: Spacing.medium) {
                    ForEach(run.pictures) { picture in choice(picture) }
                }
            } else {
                Text(detail)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(run.step == .failed ? Palette.warnTint : Palette.aiSurface, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.promoted.run")
    }

    private var title: String {
        switch run.step {
        case .making:
            String(
                localized: "\(run.client) is drawing: \(run.pictures.count) of \(PromotedPictureRun.expectedCount)",
                comment: "kind:progress-step · Make the Picture…"
            )
        case .ready: String(localized: "Choose a picture", comment: "kind:title · Make the Picture…")
        case .failed: String(localized: "No picture arrived", comment: "kind:title · Make the Picture…")
        }
    }

    private var detail: String {
        run.step == .failed
            ? String(localized: "\(run.client) ended without one. Make the picture again, or choose a file.", comment: "kind:why · Make the Picture…")
            : String(localized: "You can close this. The pictures wait on the Promoted page.", comment: "kind:description · Make the Picture…")
    }

    private func choice(_ picture: PromotedPictureProposal) -> some View {
        let isChosen = chosen == picture.file
        return Button { onPick(picture) } label: {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                PromotedPictureView(
                    source: .file(folder.url(for: picture.file, appID: run.key.appID)), size: Metrics.promotedSheetPictureSize,
                    radius: Metrics.promotedSheetPictureRadius
                )
                .overlay {
                    if isChosen {
                        RoundedRectangle(cornerRadius: Metrics.promotedSheetPictureRadius, style: .continuous)
                            .strokeBorder(Palette.accent, lineWidth: 3)
                    }
                }
                Text(picture.idea)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(width: Metrics.promotedSheetPictureSize, alignment: .leading)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .aiArrivedImage(key: picture.id, arrivedAt: picture.arrivedAt)
        .accessibilityLabel(Text("Picture: \(picture.idea)", comment: "kind:accessibility-label · one of the assistant's pictures"))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityIdentifier("pricing.promoted.run.picture.\(picture.id)")
    }
}
