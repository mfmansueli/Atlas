//
//  OverviewSkeleton.swift
//  Atlas
//

import SwiftUI

/// The Overview while the app is read for the first time: the version
/// card and the three numbers, in grey.
struct OverviewSkeleton: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            SkeletonCard(height: Metrics.overviewSkeletonCardHeight, lines: 3)
            HStack(spacing: Spacing.medium) {
                ForEach(0..<3, id: \.self) { _ in
                    SkeletonCard(height: Metrics.overviewSkeletonTileHeight, lines: 2)
                }
            }
        }
        .loadingSkeleton(LoadingCopy.overview, identifier: "overview.skeleton")
    }
}

#Preview {
    OverviewSkeleton()
        .padding()
        .frame(width: 800)
}
