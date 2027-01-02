//
//  DeviceCaptureResultsCard.swift
//  Atlas
//

import SwiftUI

/// What Atlas made of the captures (board 117, ic-vdone): each screenshot
/// with its caption, which can change here, the template, and Use. Nothing
/// is stored until Use.
struct DeviceCaptureResultsCard: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let draft: DeviceCaptureDraft

    private var model: DeviceCapturesViewModel { viewModel.deviceCaptures }

    var body: some View {
        @Bindable var model = model
        @Bindable var templates = viewModel.templateEditor
        Card {
            WrappingRow {
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    Text(draft.title)
                        .atlasTextStyle(.title3)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("captures.device.results.title")
                    Text(draft.message)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .growsInRow(minWidth: Metrics.sectionHeaderTextMinWidth)
                HStack(spacing: Spacing.small) {
                    Button(String(localized: "Change Template…", comment: "kind:button · Captures, opens the templates")) {
                        templates.isStarterSheetPresented = true
                    }
                    .secondaryButton()
                    .accessibilityIdentifier("captures.device.results.template")
                    Button(draft.useTitle) { Task { await model.useDraft() } }
                        .primaryButton()
                        .disabled(model.isSaving)
                        .accessibilityIdentifier("captures.device.results.use")
                }
                .fixedSize()
            }
            .padding(.bottom, Spacing.xxSmall)
            ForEach(draft.items) { item in
                DeviceCaptureResultRow(model: model, item: item)
                if item.id != draft.items.last?.id { Divider() }
            }
        }
        .sheet(item: $model.captionItem) { item in
            DeviceCaptureCaptionSheet(model: model, item: item)
        }
        .sheet(isPresented: $templates.isStarterSheetPresented) {
            TemplateGallerySheet(viewModel: viewModel)
        }
        .accessibilityIdentifier("captures.device.results")
    }
}
