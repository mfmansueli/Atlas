//
//  NewSubscriptionLevelPicker.swift
//  Atlas
//

import SwiftUI

/// Create Subscription's level: where the new plan goes among the group's
/// others, each level with the plans it's next to.
struct NewSubscriptionLevelPicker: View {
    let levels: SubscriptionLevels
    @Binding var level: Int

    var body: some View {
        Picker(NewSubscriptionField.level.title, selection: $level) {
            ForEach(Array(levels.choicesForNewPlan), id: \.self) { level in
                Text(SubscriptionLevelText.choice(level, in: levels)).tag(level)
            }
        }
        .accessibilityIdentifier("pricing.newSubscription.level")
    }
}
