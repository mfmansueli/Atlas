//
//  SubmitLoadingPage.swift
//  Atlas
//

import SwiftUI

/// The Submit sheet while it reads what's ready for the first time.
struct SubmitLoadingPage: View {
    let onCancel: () -> Void

    var body: some View {
        SubmitPage(
            title: String(localized: "Submit for Review", comment: "kind:button · Submit sheet, nothing checked"),
            sentence: String(localized: "Atlas is reading what’s ready.", comment: "kind:loading · Submit sheet")
        ) {
            SkeletonRows(count: 4, tile: nil, rowHeight: Metrics.submitRowHeight)
                .accessibilityHidden(true)
        } buttons: {
            Button(String(localized: "Cancel"), action: onCancel)
                .secondaryButton()
                .accessibilityIdentifier("submit.close")
        }
    }
}
