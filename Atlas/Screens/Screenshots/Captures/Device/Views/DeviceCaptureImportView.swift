//
//  DeviceCaptureImportView.swift
//  Atlas
//

import SwiftUI

/// ImportSheet (README-DS §32): the files that stay out first, each with
/// what's wrong, then the ones that go on, and nothing stored until the
/// blue button.
struct DeviceCaptureImportView: View {
    @Bindable var model: DeviceCapturesViewModel
    let content: DeviceCaptureImport
    let onChooseOthers: () -> Void

    var body: some View {
        DeviceCaptureSheetFrame(
            title: content.title, message: content.message, footer: content.footer, width: Metrics.captureImportSheetWidth
        ) {
            if !content.staying.isEmpty { group(content.stayingTitle, content.staying) }
            if !content.ready.isEmpty { group(content.readyTitle, content.ready) }
            ForEach([content.sizesNote, content.redoNote].compactMap(\.self), id: \.self) { note in
                Text(note)
                    .atlasTextStyle(.callout)
                    .monospacedDigit()
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.medium)
            }
        } buttons: {
            buttons
        }
        .onAppear { AccessibilityNotification.Announcement(content.announcement).post() }
    }

    private func group(_ title: String, _ files: [DeviceCaptureFile]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .atlasTextStyle(.subheadline)
                .fontWeight(.semibold)
                .monospacedDigit()
                .foregroundStyle(Palette.label2)
                .padding(.top, Spacing.medium)
                .padding(.bottom, Spacing.xxSmall)
                .accessibilityAddTraits(.isHeader)
            ForEach(files) { file in
                DeviceCaptureFileRow(device: content.device, file: file)
                if file.id != files.last?.id { Divider() }
            }
        }
    }

    @ViewBuilder
    private var buttons: some View {
        Button(String(localized: "Cancel", comment: "kind:button"), role: .cancel) { model.step = nil }
            .secondaryButton()
            .keyboardShortcut(.cancelAction)
            .accessibilityIdentifier("captures.device.sheet.cancel")
        let others = Button(String(localized: "Choose Other Files…", comment: "kind:button · Import Captures"), action: onChooseOthers)
            .accessibilityIdentifier("captures.device.sheet.others")
        if let title = content.actionTitle {
            if !content.staying.isEmpty { others.secondaryButton() }
            Button(title) { Task { await model.continueImport() } }
                .primaryButton(isDefault: true)
                .disabled(model.isSaving || model.isReading)
                .accessibilityIdentifier("captures.device.sheet.ok")
        } else {
            others.primaryButton(isDefault: true)
        }
    }
}
