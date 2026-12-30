//
//  AppTagsSkeleton.swift
//  Atlas
//

import SwiftUI

/// The list's shape while Apple's tags load.
struct AppTagsSkeleton: View {
    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: Spacing.small) {
                    SkeletonBlock(width: 160, height: 18)
                    SkeletonBlock(width: 340)
                }
                .padding(.bottom, Spacing.xSmall)
                ForEach(0..<4, id: \.self) { index in
                    if index > 0 { Divider() }
                    HStack {
                        SkeletonBlock(width: 120)
                        Spacer()
                        SkeletonBlock(width: 72)
                    }
                    .frame(minHeight: Metrics.appTagRowMinHeight)
                }
            }
        }
        .loadingSkeleton(LoadingCopy.appTags, identifier: "appTags.loading")
    }
}

#Preview {
    AppTagsSkeleton()
        .padding()
        .frame(width: 600)
}
