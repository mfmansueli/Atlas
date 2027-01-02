//
//  DeviceCaptureDraft+Apply.swift
//  Atlas
//

import Foundation

extension DeviceCaptureDraft {
    /// `document` with the draft's screenshots in the device's set: each
    /// capture in its place, its caption, a template when there was none,
    /// and the language in the scope. `stored` are the captures' kept files,
    /// in the items' order.
    @MainActor
    func applied(
        to document: ScreenshotsDocument, stored: [CaptureFile], template: ScreenshotTemplate, date: Date
    ) -> ScreenshotsDocument {
        var document = document
        let display = device.displayType
        let isFirstImport = document.captures.isEmpty
        var screens = document.screens(on: display) ?? []
        var imported: [CaptureImportItem] = []
        for (item, file) in zip(items, stored) {
            let place = item.placement
            let caption = caption(for: item)
            document.captures.add(ScreenshotCapture(
                id: file.id, locale: locale.code, displayType: display, slot: place.screen, source: .folder,
                fileName: item.file.fileName, pixelSize: file.pixelSize, importedAt: date
            ))
            document.captions.setCaption(caption, locale: locale.code, slot: place.captionSlot)
            // Without a caption in any language it's a screenshot without
            // text, not one that still needs its caption.
            let isCaptioned = document.captions.hasCaption(slot: place.captionSlot)
            let screen = DeviceScreen(name: place.name, captionSlot: isCaptioned ? place.captionSlot : nil)
            if screens.indices.contains(place.screen) { screens[place.screen] = screen } else { screens.append(screen) }
            if isCaptioned { imported.append(importItem(item, size: file.pixelSize)) }
        }
        document.setScreens(screens, on: display)
        let slots = (items.filter(\.hasCaption).map(\.placement.captionSlot).max() ?? -1) + 1
        if document.history == nil {
            document.history = .starting(
                with: template, date: date, note: String(localized: "Created for the imported captures", comment: "kind:label · template history")
            )
        }
        CapturesViewModel.addSlots(upTo: slots, in: &document, date: date)
        CapturesViewModel.nameSlots(in: &document, from: imported)
        if isFirstImport { document.scope.setLocalized([locale.code]) } else { document.scope.set(locale.code, included: true) }
        return document
    }

    /// The capture as the folder import describes one, to name its caption's
    /// slot after its screen.
    private func importItem(_ item: Item, size: PixelSize) -> CaptureImportItem {
        CaptureImportItem(
            candidate: CaptureCandidate(
                path: item.file.fileName, origin: .file(URL(filePath: item.file.fileName)), source: .folder, pixelSize: size,
                slotName: item.placement.name
            ),
            placement: CaptureMatchRow.Placement(locale: locale.code, displayType: device.displayType, slot: item.placement.captionSlot)
        )
    }
}
