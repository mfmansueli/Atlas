//
//  WatchSizeRule.swift
//  Atlas
//

import Foundation

/// Apple Watch screenshots must be one size in every language (board 94):
/// App Store Connect doesn't accept a mix. A file of another size than the
/// one the other languages use is refused, saying which size that is.
/// Without other languages, this language's own screenshots (and the files
/// added before it) set the size.
enum WatchSizeRule {
    /// The sizes the app's Apple Watch screenshots have now.
    struct InUse: Hashable, Sendable {
        /// Every other language's screenshots that stay after the push.
        var otherLanguages: [PixelSize] = []
        /// This language's, without the one being replaced.
        var thisLanguage: [PixelSize] = []

        static let none = InUse()
    }

    enum Verdict: Hashable, Sendable {
        case fits
        /// `uses` is the size to use; `inOtherLanguages` when the other
        /// languages set it, false when only this language's screenshots do.
        case mismatch(uses: PixelSize, inOtherLanguages: Bool)
    }

    /// The size most of `sizes` have (the first one on a tie); nil when
    /// there are none.
    static func sizeInUse(_ sizes: [PixelSize]) -> PixelSize? {
        var counts: [PixelSize: Int] = [:]
        for size in sizes { counts[size, default: 0] += 1 }
        var best: PixelSize?
        for size in sizes where best.map({ counts[size, default: 0] > counts[$0, default: 0] }) ?? true {
            best = size
        }
        return best
    }

    /// The size every language's screenshots should have: the other
    /// languages', else this one's.
    static func sizeInUse(_ inUse: InUse) -> PixelSize? {
        sizeInUse(inUse.otherLanguages) ?? sizeInUse(inUse.thisLanguage)
    }

    static func check(_ size: PixelSize, inUse: InUse) -> Verdict {
        if let other = sizeInUse(inUse.otherLanguages) {
            return size == other ? .fits : .mismatch(uses: other, inOtherLanguages: true)
        }
        if let own = sizeInUse(inUse.thisLanguage) {
            return size == own ? .fits : .mismatch(uses: own, inOtherLanguages: false)
        }
        return .fits
    }

    /// "Apple Watch screenshots must be the same size in every language.
    /// The other languages use 422 × 514."
    static func problem(uses size: PixelSize, inOtherLanguages: Bool) -> String {
        inOtherLanguages
            ? String(
                localized: "Apple Watch screenshots must be the same size in every language. The other languages use \(size.title).",
                comment: "kind:error · an Apple Watch file of another size than the other languages'"
            )
            : String(
                localized: "Apple Watch screenshots must be the same size in every language. This language uses \(size.title).",
                comment: "kind:error · an Apple Watch file of another size than this language's"
            )
    }
}
