//
//  DeviceSpec+Watch.swift
//  Atlas
//

import Foundation

// Apple Watch takes one size in every language (board 94): the Sizes
// popover's first row says the size the app's other languages already use
// and which watches have it.
extension DeviceSpec {
    /// The watches each Apple Watch size is for, as the size sheet and
    /// Restore list them.
    static func watchModels(for size: PixelSize) -> String? {
        switch (size.width, size.height) {
        case (422, 514): String(localized: "Ultra 3 and Ultra 4", comment: "kind:label · Apple Watch models")
        case (416, 496): String(localized: "Series 10, 11 and 12", comment: "kind:label · Apple Watch models")
        case (410, 502): String(localized: "Ultra and Ultra 2", comment: "kind:label · Apple Watch models")
        case (396, 484): String(localized: "Series 7, 8 and 9", comment: "kind:label · Apple Watch models")
        case (368, 448): String(localized: "Series 4 to 6, and SE", comment: "kind:label · Apple Watch models")
        case (312, 390): String(localized: "Series 1 to 3", comment: "kind:label · Apple Watch models")
        default: nil
        }
    }

    /// The size the device's line names: on Apple Watch the one the app's
    /// screenshots have, elsewhere (and without any) the main size.
    func shownSize(sizeInUse: PixelSize?) -> PixelSize {
        guard sameSizeInEveryLanguage, let sizeInUse, accepts(sizeInUse) else { return mainSize }
        return sizeInUse
    }

    /// The Sizes popover's rows. On Apple Watch, with a size the app
    /// already uses, the first row is "Lumen uses · 422 × 514 · Ultra 3 and
    /// Ultra 4" and the other sizes follow; elsewhere the table's rows.
    func sizeRows(appName: String, sizeInUse: PixelSize?) -> [SizeRow] {
        guard sameSizeInEveryLanguage, let sizeInUse, accepts(sizeInUse) else { return sizeRows }
        let others = acceptedSizes.filter { $0 != sizeInUse }
        var rows = [SizeRow(
            title: String(localized: "\(appName) uses", comment: "kind:label · Sizes popover, the Apple Watch size the app uses"),
            value: Self.watchSizeTitle(sizeInUse),
            isMain: true
        )]
        for (index, size) in others.enumerated() {
            rows.append(SizeRow(
                title: index == 0 ? String(localized: "Other sizes", comment: "kind:label · Sizes popover") : "",
                value: Self.watchSizeTitle(size)
            ))
        }
        return rows
    }

    /// "422 × 514 · Ultra 3 and Ultra 4".
    static func watchSizeTitle(_ size: PixelSize) -> String {
        guard let models = watchModels(for: size) else { return size.title }
        return "\(size.title) · \(models)"
    }
}
