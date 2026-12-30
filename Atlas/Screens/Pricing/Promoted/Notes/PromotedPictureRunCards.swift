//
//  PromotedPictureRunCards.swift
//  Atlas
//

import SwiftUI

/// Make the Picture… after its sheet was closed: that the assistant still
/// draws, that pictures wait to be chosen, or that none came.
struct PromotedPictureRunCards: View {
    let model: PromotedPurchasesModel

    var body: some View {
        ForEach(model.studio.runs(for: model.app.id)) { run in card(run) }
    }

    private func card(_ run: PromotedPictureRun) -> some View {
        let hasFailed = run.step == .failed
        return HStack(spacing: Spacing.medium) {
            if let first = run.pictures.first {
                PromotedPictureView(source: .file(model.folder.url(for: first.file, appID: run.key.appID)))
            }
            // The buttons go under the text when they'd squeeze it.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.medium) {
                    texts(run, hasFailed: hasFailed)
                        .frame(minWidth: 0, idealWidth: Metrics.promotedPreviewWidth, maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: Spacing.small) { buttons(run) }.fixedSize()
                }
                VStack(alignment: .leading, spacing: Spacing.small) {
                    texts(run, hasFailed: hasFailed)
                    FlowLayout { buttons(run) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(Spacing.medium)
        .background(hasFailed ? Palette.warnTint : Palette.aiSurface, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .aiArrived(key: run.key.owner.key + run.step.rawValue, arrivedAt: run.pictures.last?.arrivedAt)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.promoted.runCard.\(run.key.owner.id)")
    }

    private func texts(_ run: PromotedPictureRun, hasFailed: Bool) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            HStack(spacing: Spacing.xSmall) {
                Image(systemName: hasFailed ? StatusSymbol.needsYou.symbol : "sparkle")
                    .foregroundStyle(hasFailed ? Palette.warn : Palette.ai)
                    .accessibilityHidden(true)
                Text(title(run))
                    .atlasTextStyle(.headline)
                    .lineLimit(2)
            }
            Text(detail(run))
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private func buttons(_ run: PromotedPictureRun) -> some View {
        Button(String(localized: "Dismiss", comment: "kind:button")) { model.forgetPictures(of: run.key.owner) }
            .buttonStyle(.bordered)
            .controlSize(.regular)
            .accessibilityIdentifier("pricing.promoted.runCard.dismiss")
        Button(openTitle(run)) { model.choosePicture(from: run) }
            .rowActionButton()
            .accessibilityIdentifier("pricing.promoted.runCard.open")
    }

    private func openTitle(_ run: PromotedPictureRun) -> String {
        run.step == .ready
            ? String(localized: "Choose a Picture…", comment: "kind:button · Make the Picture…")
            : String(localized: "Open…", comment: "kind:button")
    }

    private func title(_ run: PromotedPictureRun) -> String {
        switch run.step {
        case .making:
            String(localized: "\(run.client) is drawing for \(run.purchaseName)", comment: "kind:title · Make the Picture…")
        case .ready:
            readyTitle(run)
        case .failed:
            String(localized: "No picture arrived for \(run.purchaseName)", comment: "kind:title · Make the Picture…")
        }
    }

    private func readyTitle(_ run: PromotedPictureRun) -> String {
        let count = run.pictures.count
        if count == 1 { return String(localized: "1 picture for \(run.purchaseName)", comment: "kind:title · Make the Picture…") }
        return String(localized: "\(count) pictures for \(run.purchaseName)", comment: "kind:title · Make the Picture…")
    }

    private func detail(_ run: PromotedPictureRun) -> String {
        switch run.step {
        case .making:
            String(localized: "\(run.pictures.count) of \(PromotedPictureRun.expectedCount) pictures so far.", comment: "kind:progress-step · Make the Picture…")
        case .ready:
            String(localized: "Choose one. Each is 1024 × 1024, with no price in it.", comment: "kind:why · Make the Picture…")
        case .failed:
            String(localized: "Ask again, or choose a file.", comment: "kind:why · Make the Picture…")
        }
    }
}
