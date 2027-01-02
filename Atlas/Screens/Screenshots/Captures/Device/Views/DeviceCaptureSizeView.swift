//
//  DeviceCaptureSizeView.swift
//  Atlas
//

import SwiftUI

/// OneSize (README-DS §32): Apple keeps one Apple Watch size per app, so of
/// files in several the person keeps one; each row says what it asks of the
/// other languages.
struct DeviceCaptureSizeView: View {
    @Bindable var model: DeviceCapturesViewModel
    let choice: DeviceCaptureSizeChoice

    var body: some View {
        DeviceCaptureSheetFrame(
            title: choice.title, message: choice.message,
            footer: String(localized: "The other files stay out.", comment: "kind:label · Import Captures, Apple Watch files of another size"),
            width: Metrics.captureSizeSheetWidth
        ) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(choice.sizes.enumerated()), id: \.element.id) { index, size in
                    row(size, position: index + 1)
                    if index < choice.sizes.count - 1 { Divider() }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(choice.title))
        } buttons: {
            Button(String(localized: "Cancel", comment: "kind:button"), role: .cancel) { model.step = nil }
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("captures.device.sheet.cancel")
            Button(String(localized: "Continue", comment: "kind:button")) { model.continueWithSize() }
                .primaryButton(isDefault: true)
                .accessibilityIdentifier("captures.device.sheet.ok")
        }
    }

    private func row(_ size: DeviceCaptureSize, position: Int) -> some View {
        let isSelected = choice.selected == size.size
        return Button {
            var choice = choice
            choice.selected = size.size
            model.step = .size(choice)
        } label: {
            HStack(spacing: Spacing.medium) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .imageScale(.large)
                    .foregroundStyle(isSelected ? Palette.accent : Palette.label2)
                DeviceCaptureThumbnail(file: size.sample, size: DeviceCaptureThumbnail.rowSize(on: model.device))
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    HStack(spacing: Spacing.small) {
                        Text(size.title)
                            .atlasTextStyle(.headline)
                            .monospacedDigit()
                        if size.isInUse {
                            Pill(text: String(localized: "In use", comment: "kind:status · the Apple Watch size the app’s screenshots have"))
                        }
                    }
                    Text(size.detail)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, Spacing.medium)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(size.accessibilityText(isSelected: isSelected, position: position, of: choice.sizes.count)))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("captures.device.size.\(size.size.width)x\(size.size.height)")
    }
}
