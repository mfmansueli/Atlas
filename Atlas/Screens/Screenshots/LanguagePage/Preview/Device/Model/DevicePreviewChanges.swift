//
//  DevicePreviewChanges.swift
//  Atlas
//

import Foundation

/// What a push changes on the page Preview draws, counted once: the
/// screenshots that are new, the ones that go, a new order, and the texts.
struct DevicePreviewChanges: Hashable, Sendable {
    var newShots = 0
    /// The one new screenshot's place, when all it changes is its caption.
    var captionShot: Int?
    var removedShots = 0
    var isReordered = false
    /// The texts that change, in the page's order.
    var texts: [ListingField] = []

    /// The number beside After the Push.
    var count: Int { newShots + removedShots + texts.count + (isReordered ? 1 : 0) }

    var isEmpty: Bool { count == 0 }

    // MARK: - After the Push

    /// "Outlined: 2 new screenshots. The subtitle is new too."
    var afterNote: String {
        [outlinedSentence, textsSentence, removedSentence, orderSentence].compactMap(\.self).joined(separator: " ")
    }

    private var outlinedSentence: String? {
        guard newShots > 0 else { return nil }
        if let captionShot {
            return String(
                localized: "Outlined: screenshot \(captionShot), with its new caption.",
                comment: "kind:caption · Preview, After the Push"
            )
        }
        return String(localized: "Outlined: \(newShots) new screenshots.", comment: "kind:caption · Preview, After the Push")
    }

    /// After the outlined screenshots the sentence says "too".
    private var textsSentence: String? {
        guard let field = texts.first else { return nil }
        guard newShots > 0 else {
            return switch field {
            case _ where texts.count > 1: String(localized: "The texts are new.", comment: "kind:caption · Preview, After the Push")
            case .name: String(localized: "The name is new.", comment: "kind:caption · Preview, After the Push")
            case .subtitle: String(localized: "The subtitle is new.", comment: "kind:caption · Preview, After the Push")
            default: String(localized: "The description is new.", comment: "kind:caption · Preview, After the Push")
            }
        }
        return switch field {
        case _ where texts.count > 1: String(localized: "The texts are new too.", comment: "kind:caption · Preview, After the Push")
        case .name: String(localized: "The name is new too.", comment: "kind:caption · Preview, After the Push")
        case .subtitle: String(localized: "The subtitle is new too.", comment: "kind:caption · Preview, After the Push")
        default: String(localized: "The description is new too.", comment: "kind:caption · Preview, After the Push")
        }
    }

    private var removedSentence: String? {
        guard removedShots > 0 else { return nil }
        return String(localized: "\(removedShots) screenshots leave the page.", comment: "kind:caption · Preview, After the Push")
    }

    private var orderSentence: String? {
        guard isReordered else { return nil }
        return String(localized: "The screenshots are in a new order.", comment: "kind:caption · Preview, After the Push")
    }

    // MARK: - Now

    /// "What people see today. Screenshot 2 still has its old caption." The
    /// first sentence only while that page is the one on the App Store.
    func nowNote(isOnAppStore: Bool) -> String? {
        let today = isOnAppStore ? String(localized: "What people see today.", comment: "kind:caption · Preview, Now") : nil
        let caption = captionShot.map { position in
            String(localized: "Screenshot \(position) still has its old caption.", comment: "kind:caption · Preview, Now")
        }
        let sentences = [today, caption].compactMap(\.self)
        return sentences.isEmpty ? nil : sentences.joined(separator: " ")
    }
}
