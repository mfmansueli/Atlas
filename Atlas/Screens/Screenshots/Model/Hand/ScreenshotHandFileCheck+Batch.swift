//
//  ScreenshotHandFileCheck+Batch.swift
//  Atlas
//

import Foundation

extension ScreenshotHandFileCheck {
    /// Checks files added together, in order. On Apple Watch the first one
    /// that fits sets the size for the rest when no language has one yet.
    static func checks(_ files: [ScreenshotHandChosenFile], device: DeviceSpec.Device, watch inUse: WatchSizeRule.InUse) -> [ScreenshotHandFileCheck] {
        var inUse = inUse
        let watchRule = device.spec.sameSizeInEveryLanguage
        return files.map { file in
            let check = ScreenshotHandFileCheck(file, device: device, watch: watchRule ? inUse : .none)
            if watchRule, check.fits, let size = file.pixelSize {
                inUse.thisLanguage.append(size)
            }
            return check
        }
    }
}
