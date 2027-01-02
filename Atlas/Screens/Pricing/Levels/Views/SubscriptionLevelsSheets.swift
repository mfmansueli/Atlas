//
//  SubscriptionLevelsSheets.swift
//  Atlas
//

import SwiftUI

/// Pricing's Change Levels sheet, shown for the view model's
/// `levelsGroupID`.
struct SubscriptionLevelsSheets: ViewModifier {
    @Bindable var viewModel: PricingViewModel

    func body(content: Content) -> some View {
        content.sheet(isPresented: isPresented) {
            if let levels = viewModel.shownLevels {
                SubscriptionLevelsSheet(
                    levels: levels,
                    onCancel: { viewModel.levelsGroupID = nil },
                    onAdd: { viewModel.queueLevels($0, of: levels) }
                )
            }
        }
    }

    private var isPresented: Binding<Bool> {
        Binding { viewModel.levelsGroupID != nil } set: { if !$0 { viewModel.levelsGroupID = nil } }
    }
}
