//
//  AppInformationPlatformMenu.swift
//  Atlas
//

import SwiftUI

/// Which platform's version General and App Review show, for an app on more
/// than one: each platform with its next version. An app on one platform
/// has nothing to pick, so it has no menu: the pages always write the next
/// version.
struct AppInformationPlatformMenu: View {
    let contexts: [StoreVersionContext]
    let selected: StoreVersionContext
    let onSelect: (_ platform: String) -> Void

    var body: some View {
        if contexts.count > 1 {
            Menu {
                ForEach(contexts, id: \.platform) { context in
                    Button {
                        onSelect(context.platform)
                    } label: {
                        if context.platform == selected.platform {
                            Image(systemName: "checkmark")
                        }
                        Text(Self.title(context))
                    }
                    .accessibilityIdentifier("appInformation.platform.\(context.platform)")
                }
            } label: {
                Text(Self.title(selected))
                    .atlasTextStyle(.subheadline)
            }
            .menuStyle(.button)
            .buttonStyle(.borderless)
            .fixedSize()
            .accessibilityLabel(Text("Platform, \(Self.title(selected))", comment: "kind:accessibility · App Information's platform menu"))
            .accessibilityIdentifier("appInformation.platformMenu")
        }
    }

    /// "iOS 1.4".
    static func title(_ context: StoreVersionContext) -> String {
        "\(context.platformTitle) \(context.nextNumber)"
    }
}

#Preview {
    let versions = [
        StorePageVersion(id: "14", listingVersion: ListingVersion("1.4", state: .prepareForSubmission), platform: "IOS"),
        StorePageVersion(id: "20", listingVersion: ListingVersion("2.0", state: .prepareForSubmission), platform: "MAC_OS"),
    ]
    let contexts = ["IOS", "MAC_OS"].map { StoreVersionContext(appID: "1", platform: $0, versions: versions) }
    AppInformationPlatformMenu(contexts: contexts, selected: contexts[0]) { _ in }
        .padding()
}
