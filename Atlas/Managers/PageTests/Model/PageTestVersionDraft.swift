//
//  PageTestVersionDraft.swift
//  Atlas
//

import Foundation

/// A version of the page being prepared on this Mac: what it shows instead
/// of the page's own icon, screenshots and App Previews. Its name is its
/// place in the test ("Version A").
struct PageTestVersionDraft: Codable, Hashable, Sendable, Identifiable {
    var id = UUID()
    var icon: PageTestIcon?
    var sets: [PageTestSet] = []
    /// The assistant that suggested it, when one did.
    var suggestedBy: String?

    var news: PageTestNews {
        PageTestNews(
            icon: icon != nil,
            screenshots: sets.contains { $0.media == .screenshots && !$0.files.isEmpty },
            appPreviews: sets.contains { $0.media == .appPreviews && !$0.files.isEmpty }
        )
    }

    /// What it shows in `locale` on a device: that language's own files,
    /// else the ones for every language.
    func files(_ media: ProductPageMedia, on displayType: ScreenshotDisplayType, in locale: String) -> [ProductPageScreenshotsPush.File] {
        let here = sets.filter { $0.media == media && $0.displayType == displayType && !$0.files.isEmpty }
        return (here.first { $0.locale == locale } ?? here.first { $0.locale == nil })?.files ?? []
    }

    /// Puts `set` in its place; one without files empties it.
    mutating func put(_ set: PageTestSet) {
        sets.removeAll { $0.hasSamePlace(as: set) }
        if !set.files.isEmpty { sets.append(set) }
    }

    /// Every file on this Mac it needs.
    var filePaths: Set<String> {
        Set(sets.flatMap(\.files).map(\.path) + [icon?.filePath].compactMap(\.self))
    }

    /// The sets to send for `locales`, in their order: iPhone before iPad,
    /// screenshots before App Previews.
    func uploads(in locales: [String]) -> [PageTestSet] {
        locales.flatMap { locale in
            PageTestDevices.all.flatMap { display in
                [ProductPageMedia.screenshots, .appPreviews].compactMap { media in
                    let files = files(media, on: display, in: locale)
                    return files.isEmpty ? nil : PageTestSet(locale: locale, displayType: display, media: media, files: files)
                }
            }
        }
    }
}
