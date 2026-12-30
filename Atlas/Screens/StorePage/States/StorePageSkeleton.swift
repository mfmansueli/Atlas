//
//  StorePageSkeleton.swift
//  Atlas
//

import SwiftUI

/// The first load: the version bar and the texts to read, as grey blocks
/// where they'll come. `showsHeader` adds the tabs, before the page has
/// its header.
struct StorePageSkeleton: View {
    var showsHeader = true

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.storePageBlockSpacing) {
            if showsHeader {
                StorePageTabsSkeleton()
            }
            SkeletonBlock(height: Metrics.versionBarMinHeight, cornerRadius: Radius.popover)
            SkeletonRows(count: 9, tile: nil, rowHeight: Metrics.readTextSkeletonHeight, showsDividers: true)
                .padding(.horizontal, Spacing.small)
        }
        .padding(.horizontal, Spacing.xLarge)
        .padding(.top, showsHeader ? Spacing.small : 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .clipped()
        .loadingSkeleton(LoadingCopy.storePage, identifier: "storePage.skeleton")
    }
}
