//
//  StoreVersionContext+Words.swift
//  Atlas
//

import Foundation

// The words every page uses for the next version, so the Store Page,
// Screenshots and App Information say the same.
extension StoreVersionContext {
    /// Apple accepted the version, and something else sent with it still
    /// needs a change: it isn't approved, and nothing goes out yet.
    var isAccepted: Bool { next.apple?.state == .accepted }

    /// "Apple is reviewing 1.4", the bar's title while the version is with
    /// Apple or after its answer; nil while it's only being written.
    var answerTitle: String? {
        switch stage {
        case .notStarted, .writing: nil
        case .waitingForApple where SampleStage.isOpen: SampleText.waitingTitle(nextNumber)
        case .waitingForApple: String(localized: "\(nextNumber) is waiting for Apple", comment: "kind:title · version card")
        case .inReview: String(localized: "Apple is reviewing \(nextNumber)", comment: "kind:title · version card")
        case .approvedWaitingForApple where isAccepted:
            String(localized: "Apple accepted \(nextNumber)", comment: "kind:title · bar over a page sent with the version")
        case .approvedWaitingForPerson, .approvedWaitingForApple:
            String(localized: "Apple approved \(nextNumber)", comment: "kind:title · version card")
        case .rejected: String(localized: "Apple rejected \(nextNumber)", comment: "kind:title · version card")
        }
    }

    /// The bar's colour for it: blue when the person can act on an
    /// approval, amber while Apple has it or wants a change.
    var answerTone: VersionBarTone {
        switch stage {
        case .notStarted, .writing, .approvedWaitingForPerson: .write
        case .waitingForApple, .inReview, .approvedWaitingForApple, .rejected: .withApple
        }
    }

    /// "10 suggestions wait until then.", the end of the bar's sentence
    /// while Apple has the version; nil when none does.
    /// `shots` are the screenshots made since that aren't pushed.
    static func waitingText(_ count: Int, shots: Int = 0) -> String? {
        switch (max(count, 0), max(shots, 0)) {
        case (0, 0): nil
        case (1, 0):
            String(localized: "1 suggestion waits until then.", comment: "kind:banner · end of the bar’s sentence while Apple has the version")
        case (_, 0):
            String(localized: "\(count) suggestions wait until then.", comment: "kind:banner · end of the bar’s sentence while Apple has the version")
        case (0, 1):
            String(localized: "1 new screenshot waits until then.", comment: "kind:banner · Screenshots’ bar while Apple has the version, not pushed")
        case (0, _):
            String(
                localized: "\(shots) new screenshots wait until then.",
                comment: "kind:banner · Screenshots’ bar while Apple has the version, not pushed"
            )
        case (1, _):
            String(
                localized: "1 suggestion and \(shotsText(shots)) wait until then.",
                comment: "kind:banner · Screenshots’ bar while Apple has the version; then “5 new screenshots”"
            )
        default:
            String(
                localized: "\(count) suggestions and \(shotsText(shots)) wait until then.",
                comment: "kind:banner · Screenshots’ bar while Apple has the version; then “5 new screenshots”"
            )
        }
    }

    private static func shotsText(_ count: Int) -> String {
        count == 1
            ? String(localized: "1 new screenshot", comment: "kind:other · Screenshots’ bar, after “3 suggestions and”")
            : String(localized: "\(count) new screenshots", comment: "kind:other · Screenshots’ bar, after “3 suggestions and”")
    }
}
