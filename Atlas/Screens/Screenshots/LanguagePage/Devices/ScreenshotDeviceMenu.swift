//
//  ScreenshotDeviceMenu.swift
//  Atlas
//

import SwiftUI

/// The device menu (board 94), in place of the iPhone · iPad · Mac
/// segments: only the devices the app runs on, in three groups (iPhone,
/// iPad and Mac, Other devices), each with its size and how many it has in
/// the language ("5 of 10", "None · required"). Choosing one shows its set.
struct ScreenshotDeviceMenu: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    var body: some View {
        let current = viewModel.viewState.device.spec
        let devices = viewModel.pageDevices
        Menu {
            ForEach(DeviceSpec.Group.allCases, id: \.self) { group in
                let rows = devices.filter { $0.spec.group == group }
                if !rows.isEmpty {
                    Section(group.title) {
                        ForEach(rows, id: \.self) { device in
                            item(device)
                        }
                    }
                }
            }
            Divider()
            Text(String(
                localized: "Only the devices \(viewModel.app.name) runs on are listed.",
                comment: "kind:label · device menu footer"
            ))
        } label: {
            Text(current.name)
        }
        .menuStyle(.button)
        .fixedSize()
        .help(String(localized: "Choose a device", comment: "kind:tooltip · device menu"))
        .accessibilityLabel(Text(String(
            localized: "Device: \(current.name), \(viewModel.deviceSize(viewModel.viewState.device, locale: locale.code).title) pixels",
            comment: "kind:a11y · device menu"
        )))
        .accessibilityHint(Text(String(localized: "Choose another device.", comment: "kind:a11y · device menu")))
        .accessibilityIdentifier("screenshots.page.device")
    }

    /// "iPhone 6.9″" over "1320 × 2868 px · 5 of 10", checked when in view.
    private func item(_ device: DeviceSpec.Device) -> some View {
        let spec = device.spec
        let status = viewModel.deviceMenuStatus(device, locale: locale.code)
        let size = viewModel.deviceSize(device, locale: locale.code)
        return Toggle(isOn: Binding(
            get: { viewModel.viewState.device == device },
            set: { _ in choose(device) }
        )) {
            Text(spec.name)
            Text(verbatim: "\(DeviceSpec.pixelsTitle(size)) · \(status)")
        }
        .accessibilityLabel(Text(verbatim: "\(spec.name), \(size.title), \(status)"))
        .accessibilityIdentifier("screenshots.page.device.\(device.rawValue)")
    }

    private func choose(_ device: DeviceSpec.Device) {
        guard viewModel.viewState.device != device else { return }
        viewModel.handSelection = nil
        viewModel.viewState.device = device
    }
}
