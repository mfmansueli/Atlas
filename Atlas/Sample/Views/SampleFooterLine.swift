//
//  SampleFooterLine.swift
//  Atlas
//

import SwiftUI

/// "Sample app. Nothing reaches Apple." at the left of a sheet's footer
/// (Review & Push, Submit); nothing in the person's own apps.
struct SampleFooterLine: View {
    @Environment(\.isSampleApp) private var isSampleApp

    var body: some View {
        if isSampleApp {
            Text(SampleText.nothingReachesApple)
                .font(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("sample.footerLine")
        }
    }
}
