//
//  StorePageTabsSkeleton.swift
//  Atlas
//

import SwiftUI

/// Where the two version tabs come while the versions are read.
struct StorePageTabsSkeleton: View {
    /// As narrow as the compact tabs, for the smallest window.
    var isCompact = false

    var body: some View {
        SkeletonBlock(
            width: Metrics.versionTabMinWidth * 2 + Metrics.versionTabsPadding * (isCompact ? -3 : 3),
            height: Metrics.versionTabHeight + Metrics.versionTabsPadding * 2,
            cornerRadius: Metrics.versionTabsRadius
        )
    }
}
