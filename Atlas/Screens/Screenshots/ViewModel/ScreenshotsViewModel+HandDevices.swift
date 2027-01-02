//
//  ScreenshotsViewModel+HandDevices.swift
//  Atlas
//

import Foundation

// The device menu, the device's line and its set (board 94): the devices
// the app runs on, each one's screenshots and count in a language (iPhone
// Duo's outer and inner displays apart, by their pixel size), the banner
// of a device without any, and the checks of the files added to it.
extension ScreenshotsViewModel {
    // MARK: - Devices

    /// The devices of the menu, in its order: the page's display types
    /// (iPhone Duo as its two displays), Apple Watch once the build has a
    /// watch app, Apple Vision Pro once the app has a visionOS version, and
    /// the device in view.
    var pageDevices: [DeviceSpec.Device] {
        var displays = Set(pageDisplays)
        if context.hasWatchApp { displays.insert(.watch) }
        if context.hasVisionVersion { displays.insert(.visionPro) }
        if context.hasMacVersion { displays.insert(.mac) }
        let current = viewState.device
        return DeviceSpec.Device.allCases.filter { displays.contains($0.displayType) || $0 == current }
    }

    // MARK: - A device's screenshots

    /// A screenshot's size in pixels: its file's, the live image's or the
    /// render's canvas; nil when unknown.
    func handPixelSize(of cell: ScreenshotCell) -> PixelSize? {
        switch cell.image {
        case let .hand(file): file.pixelSize
        case let .live(shot): shot.pixelSize
        case let .render(job): job.layout.canvas.pixelSize
        case .none: cell.live?.pixelSize
        }
    }

    /// The screenshots the page lists for a language on one device of the
    /// menu: on iPhone Duo, the display their size is for.
    func handDeviceItems(locale: String, device: DeviceSpec.Device) -> [ScreenshotHandPageItem] {
        let items = handPageItems(locale: locale, displayType: device.displayType)
        guard DeviceSpec.specs(for: device.displayType).count > 1 else { return items }
        let indices = ScreenshotHandDeviceSplit.indices(of: items.map { handPixelSize(of: $0.cell) }, on: device)
        return indices.map { items[$0] }
    }

    /// How many stay after the push on the device in a language.
    func deviceCount(locale: String, device: DeviceSpec.Device) -> Int {
        handDeviceItems(locale: locale, device: device).count { !$0.isDeleted }
    }

    /// "5 of 10".
    func deviceCountTitle(_ count: Int) -> String {
        String(localized: "\(count) of \(DeviceSpec.capacity)", comment: "kind:label · screenshots on a device, e.g. 5 of 10")
    }

    /// The menu's state of a device: "5 of 10", "None · required" or
    /// "None · optional".
    func deviceMenuStatus(_ device: DeviceSpec.Device, locale: String) -> String {
        let count = deviceCount(locale: locale, device: device)
        if count > 0 { return deviceCountTitle(count) }
        return device.spec.isRequired
            ? String(localized: "None · required", comment: "kind:status · device menu, a required device without screenshots")
            : String(localized: "None · optional", comment: "kind:status · device menu, an optional device without screenshots")
    }

    /// The banner of a device with no screenshots in this language nor the
    /// primary one; nil while they're read, and when there are some.
    func deviceEmptyNotice(locale: StoreLocale, device: DeviceSpec.Device) -> ScreenshotDeviceEmptyNotice? {
        guard !isLoading, deviceCount(locale: locale.code, device: device) == 0,
              deviceCount(locale: context.primaryLocale.code, device: device) == 0 else { return nil }
        return ScreenshotDeviceEmptyNotice(device: device, appName: app.name)
    }

    // MARK: - Apple Watch's one size

    /// The sizes of the Apple Watch screenshots that stay after the push:
    /// every other language's, and this one's without `slotID` (the one
    /// being replaced).
    func watchSizesInUse(locale: String, replacing slotID: String? = nil) -> WatchSizeRule.InUse {
        var inUse = WatchSizeRule.InUse()
        for other in pageLocales where other.code != locale {
            inUse.otherLanguages += handPageItems(locale: other.code, displayType: .watch)
                .filter { !$0.isDeleted }
                .compactMap { handPixelSize(of: $0.cell) }
        }
        inUse.thisLanguage = handPageItems(locale: locale, displayType: .watch)
            .filter { !$0.isDeleted && $0.id != slotID }
            .compactMap { handPixelSize(of: $0.cell) }
        return inUse
    }

    /// The size the device's line and its menu name.
    func deviceSize(_ device: DeviceSpec.Device, locale: String) -> PixelSize {
        let spec = device.spec
        guard spec.sameSizeInEveryLanguage else { return spec.mainSize }
        return spec.shownSize(sizeInUse: WatchSizeRule.sizeInUse(watchSizesInUse(locale: locale)))
    }

    /// The Sizes popover's rows for the device in view: on Apple Watch the
    /// size the app already uses first.
    func deviceSizeRows(_ device: DeviceSpec.Device, locale: String) -> [DeviceSpec.SizeRow] {
        let spec = device.spec
        guard spec.sameSizeInEveryLanguage else { return spec.sizeRows }
        return spec.sizeRows(appName: app.name, sizeInUse: WatchSizeRule.sizeInUse(watchSizesInUse(locale: locale)))
    }

    // MARK: - Checking files

    /// The files' checks against the device in view in the language in
    /// view, in order: its sizes, and on Apple Watch the size in use
    /// (without `slotID`, the screenshot being replaced).
    func handFileChecks(_ files: [ScreenshotHandChosenFile], replacing slotID: String? = nil) -> [ScreenshotHandFileCheck] {
        let device = viewState.device
        let inUse = device.spec.sameSizeInEveryLanguage ? watchSizesInUse(locale: currentPageLocale.code, replacing: slotID) : .none
        return ScreenshotHandFileCheck.checks(files, device: device, watch: inUse)
    }

    /// The files of `chosen` that fit the device in view.
    func handFilesThatFit(_ chosen: [ScreenshotHandChosenFile]) -> [ScreenshotHandChosenFile] {
        zip(chosen, handFileChecks(chosen)).filter(\.1.fits).map(\.0)
    }

    /// Every language's Apple Watch screenshot sizes now, for Import a
    /// Folder.
    var watchSizesByLanguage: [String: [PixelSize]] {
        var sizes: [String: [PixelSize]] = [:]
        for locale in pageLocales {
            let found = handPageItems(locale: locale.code, displayType: .watch).filter { !$0.isDeleted }.compactMap { handPixelSize(of: $0.cell) }
            if !found.isEmpty { sizes[locale.code] = found }
        }
        return sizes
    }
}
