//
//  DeviceCapturePlacement.swift
//  Atlas
//

import Foundation

/// Where a capture goes in the set of a device with screens of its own
/// (Apple Vision Pro): a file named like a screen the set has takes its
/// place and keeps its caption; the others go after the last one, each with
/// the next caption no other screen uses.
struct DeviceCapturePlacement: Hashable, Sendable {
    /// The screen's place in the set, from 0.
    let screen: Int
    /// The screen's name: the one it has, or the file's.
    let name: String
    /// The caption's slot.
    let captionSlot: Int

    /// One per file, in order; nil for the files past the set's 10.
    static func placements(for fileNames: [String], screens: [DeviceScreen]) -> [DeviceCapturePlacement?] {
        var used = Set(screens.compactMap(\.captionSlot))
        var taken: Set<Int> = []
        var next = screens.count
        func freeSlot() -> Int? {
            guard let slot = (0..<ScreenshotTemplate.maximumSlots).first(where: { !used.contains($0) }) else { return nil }
            used.insert(slot)
            return slot
        }
        return fileNames.map { fileName in
            let name = screenName(of: fileName)
            if let index = screens.firstIndex(where: { $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame }), !taken.contains(index) {
                guard let slot = screens[index].captionSlot ?? freeSlot() else { return nil }
                taken.insert(index)
                return DeviceCapturePlacement(screen: index, name: screens[index].name, captionSlot: slot)
            }
            guard next < DeviceSpec.capacity, let slot = freeSlot() else { return nil }
            defer { next += 1 }
            return DeviceCapturePlacement(screen: next, name: name, captionSlot: slot)
        }
    }

    /// "low-tide.png" → "Low tide".
    static func screenName(of fileName: String) -> String {
        let stem = (fileName as NSString).deletingPathExtension
        let words = stem.replacing(/[-_ ]+/, with: " ").trimmingCharacters(in: .whitespaces)
        guard let first = words.first else { return fileName }
        return first.uppercased() + words.dropFirst()
    }
}
