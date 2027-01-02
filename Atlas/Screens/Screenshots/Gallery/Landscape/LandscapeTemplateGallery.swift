//
//  LandscapeTemplateGallery.swift
//  Atlas
//

import SwiftUI

/// Templates for Mac and for Apple Vision Pro (README-DS §34): every one
/// that works there, shown with the app's own windows and captions. Using
/// one keeps the sheet open, marked In use; Done closes it.
struct LandscapeTemplateGallery: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let display: ScreenshotDisplayType
    let inUse: TemplateStarter?
    /// Using one changes the app's template, which History can undo; from
    /// Make Screenshots it only changes the run's look.
    var changesTheSet = true
    /// A template that's part of Pro, picked in Free.
    var onLocked: (TemplateStarter) -> Void = { _ in }
    var onUse: (TemplateStarter) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var window = SheetFit.window

    var body: some View {
        let size = SheetFit.size(Metrics.templateGallerySize, in: window)
        VStack(alignment: .leading, spacing: 0) {
            header
            ScrollView {
                LandscapeTemplateGrid(
                    viewModel: viewModel, display: display, inUse: inUse, isForRun: !changesTheSet, onLocked: onLocked, onUse: onUse
                )
                .padding(.horizontal, Spacing.xLarge)
                .padding(.vertical, Spacing.xxSmall)
                .padding(.bottom, Spacing.large)
            }
            Divider()
            footer
        }
        .frame(width: size.width, height: size.height)
        .background(Palette.window)
        .background(SheetParentSizeReader { _ in window = SheetFit.window })
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.templateGallery")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text("Templates for \(display.shortTitle)", comment: "kind:sheet-title · the template gallery; Mac or Apple Vision Pro")
                    .atlasTextStyle(.title2)
                    .accessibilityAddTraits(.isHeader)
                Text(note)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("screenshots.gallery.note")
            }
            // Apple Vision Pro has a handful, all in view.
            if display == .mac { TemplateStyleFilter(style: $viewModel.galleryStyle) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding([.horizontal, .top], Spacing.xLarge)
        .padding(.bottom, Spacing.medium)
    }

    private var footer: some View {
        HStack(spacing: Spacing.medium) {
            Text(footnote)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("screenshots.gallery.count")
            Button("Done") { dismiss() }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
                .accessibilityIdentifier("screenshots.gallery.done")
        }
        .padding(.horizontal, Spacing.xLarge)
        .padding(.vertical, Spacing.medium)
        .onExitCommand { dismiss() }
    }

    private var note: String {
        guard viewModel.document?.captures.hasCaptures(on: display) == true else {
            return String(
                localized: "Shown with an example window until \(viewModel.app.name) has captures. Changing keeps your captions.",
                comment: "kind:sheet-body · the template gallery, before the app has captures"
            )
        }
        return display == .mac
            ? String(
                localized: "Shown with \(viewModel.app.name)’s own windows and captions. Changing keeps both.",
                comment: "kind:sheet-body · the template gallery for Mac"
            )
            : String(
                localized: "Shown with \(viewModel.app.name)’s own captures and captions. Changing keeps both.",
                comment: "kind:sheet-body · the template gallery for Apple Vision Pro"
            )
    }

    /// "12 templates. You can undo a change in History."
    private var footnote: String {
        let count = viewModel.landscapeCount(on: display, in: display == .mac ? viewModel.galleryStyle : nil)
        return changesTheSet
            ? String(localized: "\(count). You can undo a change in History.", comment: "kind:footnote · the template gallery; \"12 templates\"")
            : count
    }
}
