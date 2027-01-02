//
//  PageTestDebugDrafts.swift
//  Atlas
//

#if DEBUG
import CoreGraphics
import Foundation

/// The tests being prepared in the page test scenes: Lumen's finished
/// screenshots in another order, as files on this Mac.
@MainActor
enum PageTestDebugDrafts {
    /// Version A with new screenshots, Version B with new screenshots and
    /// icon.
    static func twoVersions(in folder: ProductPageFilesFolder) -> PageTestDraft {
        let icon = PageTestIcon(name: SamplePageTestData.warmIcon)
        return PageTestDraft(versions: [
            PageTestVersionDraft(sets: sets([1, 0, 2, 3, 4], in: folder)),
            PageTestVersionDraft(icon: icon, sets: sets([2, 1, 0, 3, 4], in: folder)),
        ])
    }

    /// Version B has an image chosen on this Mac, which the app doesn't have.
    static func missingIcon(in folder: ProductPageFilesFolder) -> PageTestDraft {
        let side = PageTestVersionEditor.iconSide
        let image = ProductPageChosenFile(
            fileName: "AppIcon-Sunrise.png",
            data: ScreenshotsHandDebugFiles.png(PixelSize(width: side, height: side), red: 0.94, green: 0.52, blue: 0.24), pixelSize: nil
        )
        let path = try? folder.save([image], appID: SampleApps.AppID.lumen).first?.path
        return PageTestDraft(versions: [
            PageTestVersionDraft(sets: sets([1, 0, 2, 3, 4], in: folder)),
            PageTestVersionDraft(icon: PageTestIcon(name: "AppIcon-Sunrise", filePath: path)),
        ])
    }

    private static func sets(_ slots: [Int], in folder: ProductPageFilesFolder) -> [PageTestSet] {
        let services = SampleScreenshotsServices()
        let files = slots.compactMap { slot -> ProductPageChosenFile? in
            guard let data = services.finishedImage(slot: slot, pixelWidth: 330).flatMap(ScreenshotPNG.data) else { return nil }
            return ProductPageChosenFile(fileName: "Lumen-\(slot + 1).png", data: data, pixelSize: nil)
        }
        guard let saved = try? folder.save(files, appID: SampleApps.AppID.lumen) else { return [] }
        return [PageTestSet(locale: nil, displayType: .iPhone, media: .screenshots, files: saved)]
    }
}
#endif
