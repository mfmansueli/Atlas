//
//  TemplateGallerySheet.swift
//  Atlas
//

import SwiftUI

/// Templates… and Change Template…: every gallery template previewed with
/// the app's own captions and captures, filtered by style. Switching starts
/// a new version; captions and captures stay. A Mac or Apple Vision Pro
/// app gets the landscape gallery (README-DS §34), which stays open.
struct TemplateGallerySheet: View {
    @Bindable var viewModel: ScreenshotsViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(ProGate.self) private var pro: ProGate?

    private var model: TemplateEditorViewModel { viewModel.templateEditor }

    var body: some View {
        if let display = viewModel.landscapeDisplay {
            LandscapeTemplateGallery(
                viewModel: viewModel, display: display, inUse: viewModel.document?.template?.starter, onLocked: needingPro
            ) { starter in
                Task { await model.switchStarter(starter, closing: false) }
            }
        } else {
            portrait
        }
    }

    private var portrait: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text("Templates")
                    .font(.title2.weight(.semibold))
                Text(model.starterSheetNote)
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding([.horizontal, .top], Spacing.xLarge)
            .padding(.bottom, Spacing.medium)
            HStack(spacing: Spacing.small) {
                TemplateStyleFilter(style: $viewModel.galleryStyle)
                Spacer(minLength: Spacing.small)
                Text(viewModel.galleryCount)
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(1)
                    .accessibilityIdentifier("screenshots.gallery.count")
            }
            .padding(.horizontal, Spacing.xLarge)
            .padding(.bottom, Spacing.medium)
            ScrollView {
                TemplateGalleryGrid(viewModel: viewModel, isFirstRun: false, onLocked: needingPro) { starter in
                    Task { await model.switchStarter(starter) }
                }
                .padding(.horizontal, Spacing.xLarge)
                .padding(.bottom, Spacing.large)
            }
            Divider()
            HStack {
                Text("Switching starts a new template version. Captions and captures stay as they are.")
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
                    .layoutPriority(1)
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("screenshots.gallery.done")
            }
            .padding(Spacing.large)
            .onExitCommand { dismiss() }
        }
        .frame(minWidth: 640, idealWidth: 940, maxWidth: 940, minHeight: 480, idealHeight: 760, maxHeight: 900)
        .task { await viewModel.renderStarterPreviews() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.templateGallery")
    }

    /// A template that's part of Pro, in Free: the sheet closes for the
    /// paywall, whose continue button switches to it once Pro is bought.
    private func needingPro(_ starter: TemplateStarter) {
        dismiss()
        Task {
            // One sheet at a time: after this one has left.
            try? await Task.sleep(for: .milliseconds(350))
            pro.require(.template) { Task { await model.switchStarter(starter) } }
        }
    }
}
