//
//  DeviceSpec+Table.swift
//  Atlas
//

import Foundation

// The one table of screenshot sizes (board 94). Source: App Store Connect
// Help → Screenshot specifications, checked 26 November 2026. Apple changes
// these with each new device: check them before each release.
extension DeviceSpec {
    /// Every device, in the device menu's order.
    static let all: [DeviceSpec] = [iPhone, iPhoneDuoOuter, iPhoneDuoInner, iPad, mac, visionPro, watch, appleTV]

    static func spec(_ id: Device) -> DeviceSpec {
        all.first { $0.id == id } ?? iPhone
    }

    /// The specs whose screenshots go in `display`'s App Store Connect set:
    /// two for iPhone Duo (outer, then inner), one for the others.
    static func specs(for display: ScreenshotDisplayType) -> [DeviceSpec] {
        all.filter { $0.displayType == display }
    }

    /// Every size `display`'s set takes, main sizes first.
    static func acceptedSizes(for display: ScreenshotDisplayType) -> [PixelSize] {
        let specs = specs(for: display).sorted { lhs, _ in lhs.id == Device(displayType: display) }
        var sizes: [PixelSize] = []
        for size in specs.map(\.mainSize) + specs.flatMap(\.alsoAccepted) where !sizes.contains(size) {
            sizes.append(size)
        }
        return sizes
    }

    /// The spec a file of `size` belongs to in `display`'s set: on iPhone
    /// Duo, the outer or inner display by its size.
    static func spec(for size: PixelSize, on display: ScreenshotDisplayType) -> DeviceSpec? {
        specs(for: display).first { $0.accepts(size) }
    }

    /// The Sizes popover's last line.
    func footer(appName: String) -> String {
        switch id {
        case .iPhone:
            String(localized: "Apple needs at least one iPhone screenshot for every app that runs on iPhone.", comment: "kind:label · Sizes popover")
        case .iPhoneDuoOuter, .iPhoneDuoInner:
            String(localized: "Each display has its own set, in each language.", comment: "kind:label · Sizes popover")
        case .iPad:
            String(localized: "Required because \(appName) runs on iPad.", comment: "kind:label · Sizes popover")
        case .mac:
            String(localized: "Required for the Mac app.", comment: "kind:label · Sizes popover")
        case .visionPro:
            String(localized: "Required for the visionOS app.", comment: "kind:label · Sizes popover")
        case .watch:
            String(localized: "Pick one size and use it in every language: Apple doesn’t accept a mix.", comment: "kind:label · Sizes popover")
        case .appleTV:
            String(localized: "Required for the tvOS app.", comment: "kind:label · Sizes popover")
        }
    }

    // MARK: - The devices

    static let iPhone = DeviceSpec(
        id: .iPhone,
        group: .iPhone,
        name: String(localized: "iPhone 6.9″", comment: "kind:label · device"),
        shortName: String(localized: "iPhone", comment: "kind:label · device"),
        mainSize: PixelSize(width: 1320, height: 2868),
        alsoAccepted: [PixelSize(width: 1290, height: 2796), PixelSize(width: 1260, height: 2736)],
        takesTurned: true,
        pieces: Pieces(
            hasHeaderAndSearch: true, takesAppPreviews: true, recordsAppPreview: true, showsCaptions: true, captures: .matched
        ),
        isRequired: true,
        requirement: String(localized: "Required for apps that run on iPhone.", comment: "kind:label · device rule"),
        note: String(localized: "Smaller iPhones use these, scaled", comment: "kind:label · device note"),
        sizeRows: [
            SizeRow(
                title: String(localized: "Use", comment: "kind:label · Sizes popover"),
                value: String(localized: "1320 × 2868 portrait · 2868 × 1320 landscape", comment: "kind:label · Sizes popover"),
                isMain: true
            ),
            SizeRow(title: String(localized: "Also accepted", comment: "kind:label · Sizes popover"), value: "1290 × 2796 · 1260 × 2736"),
            SizeRow(
                title: String(localized: "Smaller iPhones", comment: "kind:label · Sizes popover"),
                value: String(localized: "6.5″, 6.3″, 6.1″ and older use these, scaled, unless you add their own size", comment: "kind:label · Sizes popover")
            ),
        ],
        sameSizeInEveryLanguage: false
    )

    static let iPhoneDuoOuter = DeviceSpec(
        id: .iPhoneDuoOuter,
        group: .iPhone,
        name: String(localized: "iPhone Duo · outer display", comment: "kind:label · device"),
        shortName: String(localized: "iPhone Duo", comment: "kind:label · device"),
        mainSize: PixelSize(width: 1398, height: 2034),
        alsoAccepted: [],
        takesTurned: true,
        pieces: Pieces(
            hasHeaderAndSearch: true, takesAppPreviews: false, recordsAppPreview: false, showsCaptions: false, captures: .matched
        ),
        isRequired: false,
        requirement: String(
            localized: "Optional until April 2027, then required for apps built with the iOS 27.1 SDK or later.",
            comment: "kind:label · device rule"
        ),
        note: String(localized: "Adds a Made for iPhone Duo badge to the page", comment: "kind:label · device note"),
        sizeRows: [
            SizeRow(
                title: String(localized: "Outer display", comment: "kind:label · Sizes popover"),
                value: String(localized: "1398 × 2034 portrait · 2034 × 1398 landscape", comment: "kind:label · Sizes popover"),
                isMain: true
            ),
            SizeRow(
                title: String(localized: "Inner display", comment: "kind:label · Sizes popover"),
                value: String(localized: "2007 × 2853 portrait · 2853 × 2007 landscape", comment: "kind:label · Sizes popover")
            ),
            SizeRow(
                title: String(localized: "Required", comment: "kind:label · Sizes popover"),
                value: String(localized: "From April 2027, for apps built with the iOS 27.1 SDK or later", comment: "kind:label · Sizes popover")
            ),
        ],
        sameSizeInEveryLanguage: false
    )

    static let iPhoneDuoInner = DeviceSpec(
        id: .iPhoneDuoInner,
        group: .iPhone,
        name: String(localized: "iPhone Duo · inner display", comment: "kind:label · device"),
        shortName: String(localized: "iPhone Duo", comment: "kind:label · device"),
        mainSize: PixelSize(width: 2007, height: 2853),
        alsoAccepted: [],
        takesTurned: true,
        pieces: Pieces(
            hasHeaderAndSearch: true, takesAppPreviews: false, recordsAppPreview: false, showsCaptions: false, captures: .matched
        ),
        isRequired: false,
        requirement: String(
            localized: "Optional until April 2027, then required for apps built with the iOS 27.1 SDK or later.",
            comment: "kind:label · device rule"
        ),
        note: String(localized: "Adds a Made for iPhone Duo badge to the page", comment: "kind:label · device note"),
        sizeRows: [
            SizeRow(
                title: String(localized: "Inner display", comment: "kind:label · Sizes popover"),
                value: String(localized: "2007 × 2853 portrait · 2853 × 2007 landscape", comment: "kind:label · Sizes popover"),
                isMain: true
            ),
            SizeRow(
                title: String(localized: "Outer display", comment: "kind:label · Sizes popover"),
                value: String(localized: "1398 × 2034 portrait · 2034 × 1398 landscape", comment: "kind:label · Sizes popover")
            ),
            SizeRow(
                title: String(localized: "Required", comment: "kind:label · Sizes popover"),
                value: String(localized: "From April 2027, for apps built with the iOS 27.1 SDK or later", comment: "kind:label · Sizes popover")
            ),
        ],
        sameSizeInEveryLanguage: false
    )

    static let iPad = DeviceSpec(
        id: .iPad,
        group: .iPadAndMac,
        name: String(localized: "iPad 13″", comment: "kind:label · device"),
        shortName: String(localized: "iPad", comment: "kind:label · device"),
        mainSize: PixelSize(width: 2064, height: 2752),
        alsoAccepted: [PixelSize(width: 2048, height: 2732)],
        takesTurned: true,
        pieces: Pieces(
            hasHeaderAndSearch: true, takesAppPreviews: true, recordsAppPreview: true, showsCaptions: true, captures: .matched
        ),
        isRequired: true,
        requirement: String(localized: "Required if the app runs on iPad.", comment: "kind:label · device rule"),
        note: String(localized: "Smaller iPads use these, scaled", comment: "kind:label · device note"),
        sizeRows: [
            SizeRow(
                title: String(localized: "Use", comment: "kind:label · Sizes popover"),
                value: String(localized: "2064 × 2752 portrait · 2752 × 2064 landscape", comment: "kind:label · Sizes popover"),
                isMain: true
            ),
            SizeRow(title: String(localized: "Also accepted", comment: "kind:label · Sizes popover"), value: "2048 × 2732"),
            SizeRow(
                title: String(localized: "Smaller iPads", comment: "kind:label · Sizes popover"),
                value: String(localized: "11″, 10.5″ and older use these, scaled", comment: "kind:label · Sizes popover")
            ),
        ],
        sameSizeInEveryLanguage: false
    )

    static let mac = DeviceSpec(
        id: .mac,
        group: .iPadAndMac,
        name: String(localized: "Mac", comment: "kind:label · device"),
        shortName: String(localized: "Mac", comment: "kind:label · device"),
        mainSize: PixelSize(width: 2880, height: 1800),
        alsoAccepted: [PixelSize(width: 2560, height: 1600), PixelSize(width: 1440, height: 900), PixelSize(width: 1280, height: 800)],
        takesTurned: false,
        pieces: Pieces(
            hasHeaderAndSearch: false, takesAppPreviews: true, recordsAppPreview: false, showsCaptions: true, captures: .matched
        ),
        isRequired: true,
        requirement: String(localized: "Required for Mac apps.", comment: "kind:label · device rule"),
        note: String(localized: "16:10", comment: "kind:label · device note"),
        sizeRows: [
            SizeRow(title: String(localized: "Use", comment: "kind:label · Sizes popover"), value: "2880 × 1800", isMain: true),
            SizeRow(
                title: String(localized: "Also accepted", comment: "kind:label · Sizes popover"),
                value: String(localized: "2560 × 1600 · 1440 × 900 · 1280 × 800, all 16:10", comment: "kind:label · Sizes popover")
            ),
        ],
        sameSizeInEveryLanguage: false
    )

    static let visionPro = DeviceSpec(
        id: .visionPro,
        group: .other,
        name: String(localized: "Apple Vision Pro", comment: "kind:label · device"),
        shortName: String(localized: "Vision Pro", comment: "kind:label · device"),
        mainSize: PixelSize(width: 3840, height: 2160),
        alsoAccepted: [],
        takesTurned: false,
        pieces: Pieces(
            hasHeaderAndSearch: false, takesAppPreviews: true, recordsAppPreview: false, showsCaptions: true, captures: .framed
        ),
        isRequired: true,
        requirement: String(localized: "Required for visionOS apps.", comment: "kind:label · device rule"),
        note: String(localized: "16:9", comment: "kind:label · device note"),
        sizeRows: [
            SizeRow(title: String(localized: "Use", comment: "kind:label · Sizes popover"), value: "3840 × 2160", isMain: true),
        ],
        sameSizeInEveryLanguage: false
    )

    static let watch = DeviceSpec(
        id: .watch,
        group: .other,
        name: String(localized: "Apple Watch", comment: "kind:label · device"),
        shortName: String(localized: "Apple Watch", comment: "kind:label · device"),
        mainSize: PixelSize(width: 422, height: 514),
        alsoAccepted: [
            PixelSize(width: 416, height: 496), PixelSize(width: 410, height: 502), PixelSize(width: 396, height: 484),
            PixelSize(width: 368, height: 448), PixelSize(width: 312, height: 390),
        ],
        takesTurned: false,
        pieces: Pieces(
            hasHeaderAndSearch: false, takesAppPreviews: false, recordsAppPreview: false, showsCaptions: false, captures: .finished
        ),
        isRequired: true,
        requirement: String(localized: "Required for Apple Watch apps.", comment: "kind:label · device rule"),
        note: String(localized: "The same size in every language", comment: "kind:label · device note"),
        sizeRows: [
            SizeRow(
                title: String(localized: "Use", comment: "kind:label · Sizes popover"),
                value: watchSizeTitle(PixelSize(width: 422, height: 514)),
                isMain: true
            ),
            SizeRow(
                title: String(localized: "Other sizes", comment: "kind:label · Sizes popover"),
                value: watchSizeTitle(PixelSize(width: 416, height: 496))
            ),
            SizeRow(title: "", value: watchSizeTitle(PixelSize(width: 410, height: 502))),
            SizeRow(title: "", value: watchSizeTitle(PixelSize(width: 396, height: 484))),
            SizeRow(title: "", value: watchSizeTitle(PixelSize(width: 368, height: 448))),
            SizeRow(title: "", value: watchSizeTitle(PixelSize(width: 312, height: 390))),
        ],
        sameSizeInEveryLanguage: true
    )

    static let appleTV = DeviceSpec(
        id: .appleTV,
        group: .other,
        name: String(localized: "Apple TV", comment: "kind:label · device"),
        shortName: String(localized: "Apple TV", comment: "kind:label · device"),
        mainSize: PixelSize(width: 3840, height: 2160),
        alsoAccepted: [PixelSize(width: 1920, height: 1080)],
        takesTurned: false,
        pieces: Pieces(
            hasHeaderAndSearch: false, takesAppPreviews: true, recordsAppPreview: false, showsCaptions: false, captures: .matched
        ),
        isRequired: true,
        requirement: String(localized: "Required for tvOS apps.", comment: "kind:label · device rule"),
        note: String(localized: "16:9", comment: "kind:label · device note"),
        sizeRows: [
            SizeRow(title: String(localized: "Use", comment: "kind:label · Sizes popover"), value: "3840 × 2160", isMain: true),
            SizeRow(title: String(localized: "Also accepted", comment: "kind:label · Sizes popover"), value: "1920 × 1080"),
        ],
        sameSizeInEveryLanguage: false
    )
}
