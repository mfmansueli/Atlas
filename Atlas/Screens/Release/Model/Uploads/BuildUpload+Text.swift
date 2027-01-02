//
//  BuildUpload+Text.swift
//  Atlas
//

import Foundation

// An upload in plain words. Apple doesn't say what its codes mean, so the
// words are only about the state; the codes stay under Details.
extension BuildUpload {
    private var refusedText: String {
        guard errors.isEmpty else { return String(localized: "Apple couldn’t process it") }
        return String(localized: "Apple couldn’t process it and gave no reason", comment: "kind:description · a build that can’t be chosen")
    }

    /// "Apple couldn’t process it", for the list of builds.
    var statusText: String {
        switch state {
        case .awaitingUpload: String(localized: "Apple doesn’t have all of it yet", comment: "kind:description · a build that’s being uploaded")
        case .processing: String(localized: "Apple is still processing it")
        case .failed: refusedText
        case .complete: String(localized: "Ready")
        }
    }

    /// "2 warnings from Apple", on a build that went through.
    var warningText: String? {
        switch warnings.count {
        case 0: nil
        case 1: String(localized: "1 warning from Apple", comment: "kind:description · a build that went through")
        default: String(localized: "\(warnings.count) warnings from Apple", comment: "kind:description · a build that went through")
        }
    }

    /// Apple's codes and texts, one per line: why it was refused first,
    /// then the warnings and, beside them, the notes. Nil when Apple only
    /// has notes, or nothing.
    var details: String? {
        let refusals = errors.compactMap(\.text)
        let warned = warnings.compactMap(\.text).map {
            String(localized: "Warning: \($0)", comment: "kind:detail · Apple’s own text about an upload")
        }
        let noted = infos.compactMap(\.text).map {
            String(localized: "Note: \($0)", comment: "kind:detail · Apple’s own text about an upload")
        }
        guard !refusals.isEmpty || !warned.isEmpty else { return nil }
        return (refusals + warned + noted).joined(separator: "\n")
    }

    /// "Apple couldn’t process build 214. Upload a new one.", for the
    /// Submit sheet's version row while no build is ready.
    var problemText: String {
        switch state {
        case .awaitingUpload:
            String(localized: "Apple doesn’t have all of build \(number) yet.", comment: "kind:description · why a version can’t be submitted")
        case .processing, .complete:
            String(localized: "Apple is still processing build \(number).", comment: "kind:description · why a version can’t be submitted")
        case .failed:
            String(localized: "Apple couldn’t process build \(number). Upload a new one.", comment: "kind:description · why a version can’t be submitted")
        }
    }
}
