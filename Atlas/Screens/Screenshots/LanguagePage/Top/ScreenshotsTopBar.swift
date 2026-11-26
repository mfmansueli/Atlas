//
//  ScreenshotsTopBar.swift
//  Atlas
//

import SwiftUI

/// The top of Screenshots, as App Information's (board 88 / 93A): the
/// section's sentence and, under it in blue, "10 suggestions · about 5
/// min"; on the right Accept n in <language> (secondary, one language open
/// with suggestions) and Accept All Languages with its count (primary).
///
/// Agent 1 owns this file. Phase 0 stub: the old header.
struct ScreenshotsTopBar: View {
    @Bindable var viewModel: ScreenshotsViewModel

    var body: some View {
        ScreenshotsPageHeader(viewModel: viewModel)
    }
}
