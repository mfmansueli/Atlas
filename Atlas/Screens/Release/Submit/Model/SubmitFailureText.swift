//
//  SubmitFailureText.swift
//  Atlas
//

import Foundation

/// A Submit that stopped, in Atlas's words: what App Store Connect didn't
/// take, by name, with its own words under Details.
struct SubmitFailureText {
    var names: [ReviewItemPart: String]

    func copy(_ error: any Error) -> AppleErrorCopy {
        guard let failure = error as? SubmissionFailure else {
            return AppleErrorCopy(String(localized: "Nothing was submitted.", comment: "kind:error · Submit sheet"), error: error)
        }
        // Atlas stopped it itself: its message says all of it.
        switch failure.step {
        case .placeTaken, .alreadySent, .someoneAdded, .tooMany: return AppleErrorCopy(summary: failure.message, details: nil)
        default: break
        }
        var summary = "\(what(failure.step)) \(String(localized: "Nothing went to App Review.", comment: "kind:error · Submit sheet"))"
        if failure.leavesDraft {
            summary += " " + (failure.isRefusal
                ? String(localized: "A draft stays in App Store Connect.", comment: "kind:error · Submit sheet")
                : String(localized: "Submit again to go on from here.", comment: "kind:error · Submit sheet"))
        }
        return AppleErrorCopy(summary: summary, details: naming(details(of: failure)))
    }

    private func what(_ step: SubmissionFailure.Step) -> String {
        switch step {
        case .attachBuild: String(localized: "App Store Connect didn’t take the build.", comment: "kind:error · Submit sheet")
        case .encryption: String(localized: "The encryption answer wasn’t saved.", comment: "kind:error · Submit sheet")
        case .release, .phasedRelease: String(localized: "How it’s released wasn’t saved.", comment: "kind:error · Submit sheet")
        case .readSubmissions: String(localized: "Atlas couldn’t read what Apple has.", comment: "kind:error · Submit sheet")
        case let .add(part): String(localized: "App Store Connect didn’t take \(name(part)).", comment: "kind:error · Submit sheet, an item’s name")
        case let .remove(part): String(localized: "\(name(part)) couldn’t be taken out.", comment: "kind:error · Submit sheet, an item’s name")
        case .createSubmission, .send, .placeTaken, .alreadySent, .someoneAdded, .tooMany:
            String(localized: "App Store Connect didn’t take the review.", comment: "kind:error · Submit sheet")
        }
    }

    private func name(_ part: ReviewItemPart) -> String {
        names[part] ?? SubmitInsideBuilder.kindTitle(part.kind)
    }

    private func details(of failure: SubmissionFailure) -> String? {
        failure.underlying.flatMap { AppleErrorCopy.details(for: $0) } ?? failure.message
    }

    /// "(In-App Event 6740000000)" in App Store Connect's reasons, as the
    /// thing's name: "(“Holidays 2026”)".
    func naming(_ message: String?) -> String? {
        guard var text = message else { return nil }
        for (part, name) in names {
            for marker in [AppStoreConnectError.eventMarker, AppStoreConnectError.reviewItemMarker] {
                text = text.replacingOccurrences(of: "(\(marker)\(part.resourceID))", with: "(“\(name)”)")
            }
        }
        return text
    }
}
