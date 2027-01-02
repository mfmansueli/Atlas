//
//  DeviceCaptureSheetFrame.swift
//  Atlas
//

import SwiftUI

/// The frame of Import Captures…'s sheets: the title and its line, the
/// list, which is all that scrolls, then what happens to the files beside
/// the buttons.
struct DeviceCaptureSheetFrame<Content: View, Buttons: View>: View {
    let title: String
    let message: String
    let footer: String?
    let width: CGFloat
    @ViewBuilder let content: () -> Content
    @ViewBuilder let buttons: () -> Buttons

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(title)
                    .atlasTextStyle(.title2)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("captures.device.sheet.title")
                Text(message)
                    .atlasTextStyle(.callout)
                    .monospacedDigit()
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding([.horizontal, .top], Spacing.xLarge)
            .padding(.bottom, Spacing.medium)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) { content() }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Spacing.xLarge)
                    .padding(.bottom, Spacing.large)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: Metrics.captureImportListMaxHeight)
            .fixedSize(horizontal: false, vertical: true)
            Divider()
            ReviewSheetFooter(sentenceAlignment: .leading) {
                EmptyView()
            } sentence: {
                Text(footer ?? "")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .accessibilityIdentifier("captures.device.sheet.footer")
            } buttons: {
                buttons()
            }
            .padding(Spacing.large)
        }
        .frame(width: width)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("captures.device.sheet")
    }
}
