//
//  ConnectKeyKindPicker.swift
//  Atlas
//

import SwiftUI

/// "Team key | My own key" above the form (README-DS §27.2): a team key is
/// an Admin's; an own key is the person's, with what their role can do.
struct ConnectKeyKindPicker: View {
    @Binding var selection: AppStoreConnectKeyKind

    var body: some View {
        FittingSegmentedPicker(
            label: OwnKeyCopy.kindLabel,
            options: AppStoreConnectKeyKind.allCases.map { ($0, $0.title) },
            selection: $selection
        )
        .fixedSize()
        .accessibilityIdentifier("connect.keyKind")
    }
}
