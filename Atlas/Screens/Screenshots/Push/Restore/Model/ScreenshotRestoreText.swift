//
//  ScreenshotRestoreText.swift
//  Atlas
//

import Foundation

/// The words of Restore previous screenshots (README-DS §33).
enum ScreenshotRestoreText {
    /// "From before the push of December 28, 14:32. Apple Watch has one size,
    /// so all 3 languages go back together."
    static func subtitle(date: Date, together languages: Int?) -> String {
        let from = String(localized: "From before the push of \(WatchSizeText.moment(date)).", comment: "kind:sheet-body · Restore previous screenshots")
        guard let languages, languages > 1 else { return from }
        let why = String(
            localized: "Apple Watch has one size, so all \(languages) languages go back together.",
            comment: "kind:sheet-body · Restore previous screenshots"
        )
        return "\(from) \(why)"
    }

    /// "5 screenshots", or "Had none · used English (U.S.)".
    static func note(_ page: ScreenshotRestorePage, primaryLocaleName: String) -> String {
        guard page.hasKept else { return String(localized: "Had none · used \(primaryLocaleName)") }
        return page.comesBack.count == 1 ? String(localized: "1 screenshot") : String(localized: "\(page.comesBack.count) screenshots")
    }

    /// "Restore 15 Screenshots"; "Restore Anyway" when changes are lost.
    static func button(count: Int, losesChanges: Bool) -> String {
        if losesChanges { return String(localized: "Restore Anyway", comment: "kind:button · Restore previous screenshots, changes not pushed are lost") }
        return count == 1
            ? String(localized: "Restore 1 Screenshot", comment: "kind:button · Restore previous screenshots")
            : String(localized: "Restore \(count) Screenshots", comment: "kind:button · Restore previous screenshots")
    }

    // MARK: - Comes back, Comes off

    /// "5 at 396 × 484 px · Series 7, 8 and 9".
    static func comesBack(_ images: [ScreenshotBackupImage]) -> String {
        let sizes = Set(images.map(\.pixelSize))
        guard let size = sizes.first ?? nil, sizes.count == 1 else { return images.count.formatted() }
        let count = String(localized: "\(images.count) at \(DeviceSpec.pixelsTitle(size))", comment: "kind:description · screenshots of a size")
        guard images.first?.displayType == .watch, let watches = DeviceSpec.watchModels(for: size) else { return count }
        return "\(count) · \(watches)"
    }

    /// "5 at 422 × 514 px, added by that push".
    static func comesOff(_ shots: [LiveScreenshot]) -> String {
        let sizes = Set(shots.map(\.pixelSize))
        guard let size = sizes.first ?? nil, sizes.count == 1 else {
            return String(localized: "\(shots.count), added since", comment: "kind:description · screenshots a restore takes off")
        }
        return String(localized: "\(shots.count) at \(DeviceSpec.pixelsTitle(size)), added by that push", comment: "kind:description · screenshots a restore takes off")
    }

    /// "Comes back: 5 screenshots at 396 by 484 pixels".
    static func comesBackSpoken(_ images: [ScreenshotBackupImage]) -> String {
        guard let size = images.first?.pixelSize else {
            return String(localized: "Comes back: \(images.count) screenshots", comment: "kind:accessibility-label · Restore previous screenshots")
        }
        return String(localized: "Comes back: \(images.count) screenshots at \(WatchSizeText.spoken(size))", comment: "kind:accessibility-label · Restore previous screenshots")
    }

    static func comesOffSpoken(_ shots: [LiveScreenshot]) -> String {
        guard let size = shots.first?.pixelSize else {
            return String(localized: "Comes off: \(shots.count) screenshots", comment: "kind:accessibility-label · Restore previous screenshots")
        }
        return ScreenshotSizeSwapText.comesOffSpoken(shots.count, at: size)
    }

    // MARK: - Lost changes

    static func lostTitle(_ count: Int) -> String {
        count == 1
            ? String(localized: "1 change you haven’t pushed will be lost", comment: "kind:title · Restore previous screenshots")
            : String(localized: "\(count) changes you haven’t pushed will be lost", comment: "kind:title · Restore previous screenshots")
    }

    /// "The new order in English (U.S.) and a replaced screenshot in German.
    /// Restoring puts the whole set back."
    static func lostDetail(_ items: [ScreenshotPlanItem], localeName: (String) -> String) -> String {
        "\(lostSentence(items, localeName: localeName)) \(String(localized: "Restoring puts the whole set back.", comment: "kind:inline-warning · Restore previous screenshots"))"
    }

    private static func lostSentence(_ items: [ScreenshotPlanItem], localeName: (String) -> String) -> String {
        var codes: [String] = []
        for item in items where !codes.contains(item.cell.locale) { codes.append(item.cell.locale) }
        let parts = codes.flatMap { code in lost(items.filter { $0.cell.locale == code }, in: localeName(code)) }
        guard parts.count <= 3 else {
            return codes.count > 3
                ? String(localized: "In \(codes.count) languages.", comment: "kind:inline-warning · where changes will be lost")
                : String(localized: "In \(WatchSizeText.joined(codes.map(localeName))).", comment: "kind:inline-warning · where changes will be lost")
        }
        let sentence = WatchSizeText.joined(parts)
        return "\(sentence.prefix(1).uppercased())\(sentence.dropFirst())."
    }

    /// One language's: "the new order in English (U.S.)".
    private static func lost(_ items: [ScreenshotPlanItem], in language: String) -> [String] {
        let uploads = items.count { !$0.content.isSetChange }
        let deletes = items.filter { $0.content == .delete }
        // A replaced one goes as its file and the deletion of what was there,
        // which no place on the page shows as deleted.
        let replaced = min(uploads, deletes.count { $0.handSlotID == nil })
        let added = uploads - replaced
        let deleted = deletes.count - replaced
        var parts: [String] = []
        if items.contains(where: { $0.content == .reorder }) {
            parts.append(String(localized: "the new order in \(language)", comment: "kind:inline-warning · a change that will be lost, inside a sentence"))
        }
        if replaced > 0 {
            parts.append(replaced == 1
                ? String(localized: "a replaced screenshot in \(language)", comment: "kind:inline-warning · a change that will be lost, inside a sentence")
                : String(localized: "\(replaced) replaced screenshots in \(language)", comment: "kind:inline-warning · changes that will be lost, inside a sentence"))
        }
        if added > 0 {
            parts.append(added == 1
                ? String(localized: "a new screenshot in \(language)", comment: "kind:inline-warning · a change that will be lost, inside a sentence")
                : String(localized: "\(added) new screenshots in \(language)", comment: "kind:inline-warning · changes that will be lost, inside a sentence"))
        }
        if deleted > 0 {
            parts.append(deleted == 1
                ? String(localized: "a deleted screenshot in \(language)", comment: "kind:inline-warning · a change that will be lost, inside a sentence")
                : String(localized: "\(deleted) deleted screenshots in \(language)", comment: "kind:inline-warning · changes that will be lost, inside a sentence"))
        }
        return parts
    }

    // MARK: - After

    /// "15 old screenshots are in Review & Push. Nothing was pushed.", or
    /// "… 3 changes were dropped."
    static func queued(_ count: Int, dropped: Int) -> String {
        let queued = count == 1
            ? String(localized: "1 old screenshot is in Review & Push.", comment: "kind:toast · Restore previous screenshots")
            : String(localized: "\(count) old screenshots are in Review & Push.", comment: "kind:toast · Restore previous screenshots")
        let after = switch dropped {
        case 0: String(localized: "Nothing was pushed.", comment: "kind:toast · Restore previous screenshots")
        case 1: String(localized: "1 change was dropped.", comment: "kind:toast · Restore previous screenshots")
        default: String(localized: "\(dropped) changes were dropped.", comment: "kind:toast · Restore previous screenshots")
        }
        return "\(queued) \(after)"
    }
}
