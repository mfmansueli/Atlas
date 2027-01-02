//
//  NoCapturesView.swift
//  Atlas
//

import SwiftUI

/// Sets before any capture: what a capture is, and the two ways to get
/// some.
struct NoCapturesView: View {
    let appName: String
    /// The device the app's screenshots start from.
    var symbolName = ScreenshotDisplayType.iPhone.symbolName
    var onImport: () -> Void
    var onUseLive: () -> Void

    var body: some View {
        VStack(spacing: Spacing.small) {
            Image(systemName: symbolName)
                .font(.largeTitle.weight(.light))
                .foregroundStyle(Palette.label3)
                .accessibilityHidden(true)
            Text("No captures yet")
                .font(.title3.weight(.semibold))
            Text("Captures are real screenshots of \(appName), one per language. Atlas adds template and caption, never your interface.")
                .font(.callout)
                .foregroundStyle(Palette.label2)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 460)
            HStack(spacing: Spacing.small) {
                Button("Import Captures…", action: onImport)
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("screenshots.importCaptures")
                Button(action: onUseLive) {
                    Text("Use App Store Screenshots", comment: "kind:button · Captures, starts from the screenshots App Store Connect has")
                }
                .accessibilityIdentifier("screenshots.useLive")
            }
            .padding(.top, Spacing.xxSmall)
            Text("Folders, fastlane snapshot output and Xcode test results all work.")
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
                .padding(.top, Spacing.xxSmall)
        }
        .padding(Spacing.xxLarge)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.noCaptures")
    }
}
