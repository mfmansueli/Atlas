//
//  IdeasLoadingView.swift
//  Atlas
//

import SwiftUI

/// Ideas from Apple while the first words come: what it's asking, and grey
/// cards.
struct IdeasLoadingView: View {
    private static var message: LoadingMessage {
        LoadingMessage(
            spoken: String(localized: "Asking Apple Ads for ideas", comment: "kind:accessibility-label · Ideas from Apple"),
            line: String(localized: "Asking Apple Ads for ideas…", comment: "kind:loading · Ideas from Apple")
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.wordCardSpacing) {
            if let line = Self.message.line { LoadingLine(text: line) }
            ForEach(0..<3, id: \.self) { _ in
                SkeletonCard(height: nil, lines: 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .loadingSkeleton(Self.message, identifier: "words.ideas.loading")
    }
}

#Preview {
    IdeasLoadingView()
        .padding()
        .frame(width: 720)
}
