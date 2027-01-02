//
//  DeviceCaptureImport.swift
//  Atlas
//

import Foundation

/// The Import sheet's content (board 117, README-DS §32): the files the
/// person chose, the ones that can't be used first, and the words around
/// them. Nothing is stored until the sheet's button.
struct DeviceCaptureImport: Hashable, Sendable {
    let device: DeviceSpec.Device
    /// "English (U.S.)": where the screenshots go.
    let language: String
    /// The ones that stay out first, then the ones that can be used.
    let files: [DeviceCaptureFile]
    /// Apple Watch: the language's screenshots of another size, which these
    /// replace.
    var replacedCount = 0
    /// Apple Watch: the languages whose screenshots have another size.
    var languagesToRedo: [String] = []

    init(device: DeviceSpec.Device, language: String, files: [DeviceCaptureFile], replacedCount: Int = 0, languagesToRedo: [String] = []) {
        self.device = device
        self.language = language
        self.files = files.filter { !$0.isReady } + files.filter(\.isReady)
        self.replacedCount = replacedCount
        self.languagesToRedo = languagesToRedo
    }

    private var isFinished: Bool { device.spec.pieces.captures == .finished }

    var ready: [DeviceCaptureFile] { files.filter(\.isReady) }
    var staying: [DeviceCaptureFile] { files.filter { !$0.isReady } }

    /// "Import 5 captures", "Import 2 of 4 captures", "None of these fit".
    var title: String {
        let fitting = ready.count
        guard fitting > 0 else { return String(localized: "None of these fit", comment: "kind:sheet-title · Import Captures") }
        guard fitting == files.count else {
            return String(localized: "Import \(fitting) of \(files.count) captures", comment: "kind:sheet-title · Import Captures")
        }
        return fitting == 1
            ? String(localized: "Import 1 capture", comment: "kind:sheet-title · Import Captures")
            : String(localized: "Import \(fitting) captures", comment: "kind:sheet-title · Import Captures")
    }

    /// What becomes of them, or the size Apple takes.
    var message: String {
        let spec = device.spec
        if files.contains(where: { $0.problem?.isWrongSize == true }) {
            return isFinished
                ? String(
                    localized: "\(spec.name) screenshots must be one of \(spec.acceptedSizes.count) exact sizes. Atlas doesn’t stretch images.",
                    comment: "kind:description · Import Captures, files of another size"
                )
                : String(
                    localized: "Apple takes only \(spec.mainSizeTitle) for \(spec.name). Atlas doesn’t stretch images.",
                    comment: "kind:description · Import Captures, files of another size"
                )
        }
        return isFinished
            ? String(
                localized: "They become \(language) screenshots as they are. Atlas adds nothing to them.",
                comment: "kind:description · Import Captures, Apple Watch"
            )
            : String(
                localized: "Next, Atlas puts each one in a window and adds the caption. You check them before they’re used.",
                comment: "kind:description · Import Captures, Apple Vision Pro"
            )
    }

    /// Over the files that stay out: "Wrong size" when that's all there is.
    var stayingTitle: String {
        staying.allSatisfy { $0.problem?.isWrongSize == true }
            ? String(localized: "Wrong size", comment: "kind:section-title · Import Captures")
            : String(localized: "Can’t be used", comment: "kind:section-title · Import Captures")
    }

    /// Over the others: "422 × 514 px · Ultra 3 and Ultra 4", "English
    /// (U.S.) · 3840 × 2160 px"; "Ready" under the ones that stay out.
    var readyTitle: String {
        guard staying.isEmpty, let size = ready.first?.file.pixelSize else {
            return String(localized: "Ready", comment: "kind:section-title · Import Captures, the files that can be used")
        }
        let title = DeviceSpec.pixelsTitle(size)
        guard isFinished else { return "\(language) · \(title)" }
        return DeviceSpec.watchModels(for: size).map { "\(title) · \($0)" } ?? title
    }

    /// Under the list when nothing fits: every size that works.
    var sizesNote: String? {
        guard ready.isEmpty, isFinished else { return nil }
        let sizes = device.spec.acceptedSizes.map(\.title).formatted(.list(type: .and))
        return String(localized: "Sizes that work: \(sizes) px.", comment: "kind:description · Import Captures, when no file fits")
    }

    /// Beside the buttons.
    var footer: String? {
        guard !ready.isEmpty else { return nil }
        switch staying.count {
        case 0: return isFinished ? waitingText : nil
        case 1: return String(localized: "1 stays out.", comment: "kind:label · Import Captures, files that can’t be used")
        default: return String(localized: "\(staying.count) stay out.", comment: "kind:label · Import Captures, files that can’t be used")
        }
    }

    private var waitingText: String {
        replacedCount > 0
            ? String(localized: "They replace the \(replacedCount) there now, and wait in Review & Push.", comment: "kind:label · Import Captures, another Apple Watch size")
            : String(localized: "They wait in Review & Push.", comment: "kind:label · Import Captures")
    }

    /// "German and Japanese would need new screenshots in this size."
    var redoNote: String? {
        ready.isEmpty ? nil : DeviceCaptureSize.redoText(languagesToRedo)
    }

    /// Add 5 Screenshots, Continue, Continue with 2; nil when nothing fits.
    var actionTitle: String? {
        let count = ready.count
        guard count > 0 else { return nil }
        if isFinished {
            return count == 1
                ? String(localized: "Add 1 Screenshot", comment: "kind:button · Import Captures")
                : String(localized: "Add \(count) Screenshots", comment: "kind:button · Import Captures")
        }
        return staying.isEmpty
            ? String(localized: "Continue", comment: "kind:button")
            : String(localized: "Continue with \(count)", comment: "kind:button · Import Captures, with the files that fit")
    }

    /// VoiceOver, as the sheet opens: "Import 2 of 4 captures. 2 have the
    /// wrong size."
    var announcement: String {
        let wrong = files.count { $0.problem?.isWrongSize == true }
        switch wrong {
        case 0: return title
        case 1: return String(localized: "\(title). 1 has the wrong size.", comment: "kind:a11y · Import Captures, as the sheet opens")
        default: return String(localized: "\(title). \(wrong) have the wrong size.", comment: "kind:a11y · Import Captures, as the sheet opens")
        }
    }
}
