//
//  StorePagePlatformMenu.swift
//  Atlas
//

import SwiftUI

/// "iOS ⌄": whose versions the Store Page shows, only for an app on more
/// than one platform. Each platform has its own version on the App Store
/// and its own next one.
struct StorePagePlatformMenu: View {
    let viewModel: StorePageViewModel
    let platform: String

    var body: some View {
        Menu {
            Picker(selection: selection) {
                ForEach(viewModel.newVersionPlatforms, id: \.self) { platform in
                    Text(title(of: platform)).tag(platform)
                }
            } label: {
                Text("Platform")
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            Text(title(of: platform))
        }
        .buttonStyle(.borderless)
        .fixedSize()
        .accessibilityLabel(Text("Platform"))
        .accessibilityValue(Text(title(of: platform)))
        .accessibilityIdentifier("storePage.platform")
    }

    private var selection: Binding<String> {
        Binding {
            platform
        } set: { platform in
            Task { await viewModel.selectPlatform(platform) }
        }
    }

    private func title(of platform: String) -> String {
        StorePageVersion.title(ofPlatform: platform) ?? platform
    }
}
