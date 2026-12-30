//
//  PromotedPictureSection.swift
//  Atlas
//

import SwiftUI
import UniformTypeIdentifiers

/// The picture's part of a sheet: the one there is, Choose File… and Make
/// the Picture…, what's wrong with a file right away, and the assistant's
/// pictures to choose from.
struct PromotedPictureSection: View {
    let model: PromotedPurchasesModel
    /// Whose it is; nil until a purchase is chosen.
    let owner: PromotedPurchaseOwner?
    let draft: PromotedPictureDraft
    /// Shown until a new one is chosen.
    let current: PromotedPictureSource
    /// What happens to the one there is.
    var note: String?

    @State private var isImporterPresented = false
    @State private var isTargeted = false
    @Environment(ProGate.self) private var pro: ProGate?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                Text("Picture", comment: "kind:group-title · a promoted purchase's sheet")
                    .atlasTextStyle(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text("1024 × 1024, no rounded corners", comment: "kind:hint · a promoted purchase's picture")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            HStack(alignment: .center, spacing: Spacing.large) {
                PromotedPictureView(
                    source: draft.url.map(PromotedPictureSource.file) ?? current, size: Metrics.promotedSheetPictureSize,
                    radius: Metrics.promotedSheetPictureRadius
                )
                .overlay {
                    if isTargeted {
                        RoundedRectangle(cornerRadius: Metrics.promotedSheetPictureRadius, style: .continuous)
                            .strokeBorder(Palette.accent, lineWidth: 2)
                    }
                }
                VStack(alignment: .leading, spacing: Spacing.small) {
                    buttons
                    status
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .contentShape(Rectangle())
            .dropDestination(for: URL.self) { urls, _ in
                guard let url = urls.first else { return false }
                draft.take(url)
                return true
            } isTargeted: { isTargeted = $0 }
            if let owner, let run = model.run(for: owner) {
                PromotedPictureRunView(run: run, chosen: draft.file, onPick: draft.pick) { model.forgetPictures(of: owner) }
            }
            if let notice = model.makeNotice {
                Text(notice)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("pricing.promoted.picture.notice")
            }
        }
        .fileImporter(isPresented: $isImporterPresented, allowedContentTypes: [.png, .jpeg]) { result in
            if case let .success(url) = result { draft.take(url) }
        }
        .onDisappear { model.makeNotice = nil }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.promoted.picture")
    }

    private var isMaking: Bool {
        guard let owner else { return false }
        return model.run(for: owner)?.step == .making
    }

    /// One above the other, equally wide: a grid's column is as wide as its
    /// widest button, with the PRO chip or in a longer language.
    private var buttons: some View {
        Grid(alignment: .leading, verticalSpacing: Spacing.small) {
            GridRow {
                Button { isImporterPresented = true } label: {
                    Text("Choose File…", comment: "kind:button")
                        .frame(minWidth: Metrics.promotedSheetButtonWidth, maxWidth: .infinity)
                }
                .secondaryButton()
                .accessibilityIdentifier("pricing.promoted.picture.choose")
            }
            GridRow {
                Button { if let owner { model.makePicture(for: owner, pro: pro) } } label: {
                    MakePictureLabel(isFree: pro.showsMarks)
                        .frame(minWidth: Metrics.promotedSheetButtonWidth, maxWidth: .infinity)
                }
                .secondaryButton()
                .disabled(owner == nil || isMaking)
                .help(Text("The assistant draws \(PromotedPictureRun.expectedCount). It never draws a price.", comment: "kind:tooltip · Make the Picture…"))
                .accessibilityIdentifier("pricing.promoted.picture.make")
            }
        }
        .fixedSize()
    }

    @ViewBuilder
    private var status: some View {
        if let problem = draft.problem ?? model.conflict(of: draft.file, for: owner) {
            InlineMessage.error(problem)
                .accessibilityIdentifier("pricing.promoted.picture.problem")
        } else if let warning = draft.warning {
            InlineMessage.warning(warning)
                .accessibilityIdentifier("pricing.promoted.picture.warning")
        } else if let summary = draft.summary {
            Text(summary)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.ok)
                .lineLimit(2)
                .accessibilityIdentifier("pricing.promoted.picture.passed")
        } else {
            Text(note ?? hint)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("pricing.promoted.picture.note")
        }
    }

    private var hint: String {
        current == .missing
            ? String(localized: "A JPG or PNG. Drop it here, or choose one.", comment: "kind:hint · a promoted purchase's picture")
            : String(localized: "App Store Connect has this one. Keep it, or choose another.", comment: "kind:hint · a promoted purchase's picture")
    }
}
