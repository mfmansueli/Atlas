//
//  OverviewLinkModel.swift
//  Atlas
//

import Foundation
import Observation

/// The link sheet: the address, checked as it's typed, and saved in every
/// language that used the broken one.
@MainActor
@Observable
final class OverviewLinkModel: Identifiable {
    enum Check: Equatable {
        case none
        case checking
        case opens
        case notAnAddress
        case notFound
        case noAnswer
    }

    let fix: OverviewLinkFix
    var text: String
    private(set) var check = Check.none

    @ObservationIgnored private let probe: any ReviewRiskURLProbing

    init(fix: OverviewLinkFix, probe: any ReviewRiskURLProbing = LiveReviewRiskURLProbe()) {
        self.fix = fix
        text = fix.url
        self.probe = probe
    }

    /// The address as typed, with https when no scheme was.
    var address: String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains("://") else { return trimmed }
        return "https://\(trimmed)"
    }

    var url: URL? {
        guard let url = URL(string: address), let scheme = url.scheme?.lowercased(), ["https", "http"].contains(scheme),
              let host = url.host(), host.contains(".") else { return nil }
        return url
    }

    /// Only a page that opens is worth saving. The old address counts once
    /// its page was fixed.
    var canSave: Bool { check == .opens }

    /// Waits for the typing to stop, then opens the page as App Review
    /// does.
    func checkAddress(after delay: Duration = .milliseconds(500)) async {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            check = .none
            return
        }
        guard let url else {
            check = .notAnAddress
            return
        }
        check = .checking
        try? await Task.sleep(for: delay)
        guard !Task.isCancelled else { return }
        let status = await probe.probe(url)
        guard !Task.isCancelled, url == self.url else { return }
        check = switch status {
        case .opens: .opens
        case .httpError: .notFound
        case .unreachable: .noAnswer
        }
    }

    /// The line under the field.
    var line: String {
        switch check {
        case .none: ""
        case .checking: String(localized: "Opening the page…", comment: "kind:loading · the link sheet")
        case .opens: String(localized: "This page opens.", comment: "kind:done-state · the link sheet")
        case .notAnAddress: String(localized: "This isn’t a web address yet.", comment: "kind:error · the link sheet")
        case .notFound: String(localized: "This page doesn’t open. Check the address.", comment: "kind:error · the link sheet")
        case .noAnswer: String(localized: "The page didn’t answer. Check the address or try again.", comment: "kind:error · the link sheet")
        }
    }
}
