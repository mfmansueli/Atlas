//
//  DeviceCaptureFileRow.swift
//  Atlas
//

import SwiftUI

/// One file in the Import sheet: its picture, name, one fact, and Ready or
/// what's wrong with it.
struct DeviceCaptureFileRow: View {
    let device: DeviceSpec.Device
    let file: DeviceCaptureFile

    var body: some View {
        HStack(spacing: Spacing.medium) {
            DeviceCaptureThumbnail(file: file.file, size: DeviceCaptureThumbnail.rowSize(on: device))
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                HStack(spacing: Spacing.small) {
                    Text(verbatim: file.file.fileName)
                        .atlasTextStyle(.headline)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if file.isComplete {
                        Pill(text: String(localized: "Ready", comment: "kind:status · a file that fits"), style: .ok)
                    }
                }
                Text(file.fact)
                    .monospacedDigit()
                    .foregroundStyle(Palette.label2)
                if let advice = file.problem?.advice(on: device) {
                    Text(advice)
                        .fontWeight(.medium)
                        .foregroundStyle(Palette.warn)
                } else if file.isReady, !file.isComplete {
                    Text(String(localized: "You can write it next", comment: "kind:label · Import Captures, a file without a caption"))
                        .foregroundStyle(Palette.label2)
                }
            }
            .atlasTextStyle(.callout)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Spacing.small)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(file.accessibilityText(on: device)))
        .accessibilityIdentifier("captures.device.file.\(file.file.fileName)")
    }
}
