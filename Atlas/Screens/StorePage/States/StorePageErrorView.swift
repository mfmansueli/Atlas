//
//  StorePageErrorView.swift
//  Atlas
//

import SwiftUI

/// Loading failed and there's nothing to show yet: why, with Apple's own
/// words behind Details, and Try Again.
struct StorePageErrorView: View {
    let message: String
    let retry: () -> Void

    @State private var showsDetails = false

    var body: some View {
        let copy = RefreshProblem.copy(fromText: message)
        ContentUnavailableView {
            Label("Couldn’t load the Store Page", systemImage: "exclamationmark.triangle")
        } description: {
            VStack(spacing: Spacing.xSmall) {
                Text(copy.summary)
                if let details = copy.details {
                    ErrorCopyDetailsButton(details: details, isPresented: $showsDetails)
                }
            }
        } actions: {
            Button("Try Again", action: retry)
                .accessibilityIdentifier("storePage.retry")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storePage.loadError")
    }
}

#Preview {
    StorePageErrorView(message: "The Store Page didn’t load. Try again.\nDetails: HTTP 503") {}
        .frame(width: 600, height: 400)
}
