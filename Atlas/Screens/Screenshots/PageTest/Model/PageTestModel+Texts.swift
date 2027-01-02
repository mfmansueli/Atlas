//
//  PageTestModel+Texts.swift
//  Atlas
//

import Foundation

extension PageTestModel {
    // MARK: - Top

    var title: String {
        switch stage {
        case .preparing: String(localized: "New page test", comment: "kind:title · page test")
        case let .waiting(test), let .running(test), let .used(test, _): test.name
        }
    }

    var subtitle: String {
        switch stage {
        case .preparing:
            String(
                localized: "Some people see another version of your page. You learn which one gets more downloads.", comment: "kind:description · page test"
            )
        case let .waiting(test): waitingText(test)
        case let .running(test): runningText(test)
        case let .used(test, version): usedText(version, in: test)
        }
    }

    private func waitingText(_ test: PageTestAtApple) -> String {
        switch test.experiment.state {
        case "ACCEPTED":
            String(localized: "App Review approved it. It starts when you say so.", comment: "kind:description · page test")
        case "REJECTED":
            String(localized: "App Review refused it. Read why in App Store Connect.", comment: "kind:description · page test")
        case "WAITING_FOR_REVIEW", "IN_REVIEW":
            String(localized: "Apple is reviewing it. You can start it once it’s approved.", comment: "kind:description · page test")
        case _ where test.experiment.reviewRequired == false:
            String(localized: "It’s ready. It starts when you say so.", comment: "kind:description · page test")
        default:
            String(localized: "It’s made. Submit it to App Review to start it.", comment: "kind:description · page test")
        }
    }

    private func runningText(_ test: PageTestAtApple) -> String {
        guard let days = days(of: test) else {
            return String(localized: "It’s running. It ends after 90 days, or when you stop it.", comment: "kind:description · page test")
        }
        let start = PageTestDays.text(days.start), end = PageTestDays.text(days.end)
        return String(
            localized: "Started \(start). Ends by \(end), or when you stop it.", comment: "kind:description · page test, “Started December 20. Ends by March 20…”"
        )
    }

    private func usedText(_ version: PageTestVersionAtApple, in test: PageTestAtApple) -> String {
        let title = test.title(of: version)
        return switch (version.screenshotCount > 0, version.previewCount > 0) {
        case (true, _):
            String(localized: "You chose \(title). Its screenshots are on your page.", comment: "kind:description · page test, the variable is “Version B”")
        case (false, true):
            String(localized: "You chose \(title). Its App Previews are on your page.", comment: "kind:description · page test, the variable is “Version B”")
        case (false, false):
            String(localized: "You chose \(title). The test is over.", comment: "kind:description · page test, the variable is “Version B”")
        }
    }

    // MARK: - Days

    func days(of test: PageTestAtApple) -> PageTestDays? {
        test.experiment.startDate.map { PageTestDays(start: $0) }
    }

    /// "Day 12", on the right while it runs.
    var dayText: String? {
        guard case let .running(test) = stage, let days = days(of: test) else { return nil }
        return String(localized: "Day \(days.day(on: services.today))", comment: "kind:label · page test, how long it has run")
    }

    // MARK: - Toolbar

    /// "Page test · running, day 12", under the section's name.
    var status: String {
        switch stage {
        case .preparing:
            return String(localized: "Page test · not started", comment: "kind:status · toolbar, Screenshots on its page test")
        case let .waiting(test):
            return String(localized: "Page test · \(test.experiment.stateTitle)", comment: "kind:status · toolbar; the variable is “in review”")
        case let .running(test):
            guard let days = days(of: test) else {
                return String(localized: "Page test · running", comment: "kind:status · toolbar, Screenshots on its page test")
            }
            return String(localized: "Page test · running, day \(days.day(on: services.today))", comment: "kind:status · toolbar, Screenshots on its page test")
        case let .used(test, version):
            let end = version.treatment.promotedDate ?? test.experiment.endDate ?? services.today
            return Calendar.current.isDate(end, inSameDayAs: services.today)
                ? String(localized: "Page test · ended today", comment: "kind:status · toolbar, Screenshots on its page test")
                : String(localized: "Page test · ended \(PageTestDays.text(end))", comment: "kind:status · toolbar; the variable is “December 31”")
        }
    }

    // MARK: - Setup

    /// "Half of the people who open the page, in all 12 languages".
    var peopleText: String {
        let place = Self.languagesText(languages.count)
        let traffic = draft.trafficProportion
        return traffic == PageTestDraft.defaultTraffic
            ? String(localized: "Half of the people who open the page, \(place)", comment: "kind:label · page test; the variable is “in all 12 languages”")
            : String(
                localized: "\(PageTestShare.text(Double(traffic))) of the people who open the page, \(place)",
                comment: "kind:label · page test; “25% of the people who open the page, in all 12 languages”"
            )
    }

    static func languagesText(_ count: Int) -> String {
        count == 1
            ? String(localized: "in its language", comment: "kind:label · page test, inside a sentence")
            : String(localized: "in all \(count) languages", comment: "kind:label · page test, inside a sentence")
    }

    /// Beside Save for Later and Submit the Test….
    var footer: String {
        problems.first?.footer ?? String(
            localized: "Apple reviews the versions first. Only people on iPhone and iPad see them.", comment: "kind:safety-line · page test"
        )
    }

    /// What it's called when the person doesn't name it.
    var suggestedName: String {
        draft.name.isEmpty
            ? String(
                localized: "Page test \(services.today.formatted(.dateTime.month(.abbreviated).day()))", comment: "kind:label · page test, its name; “Page test Dec 31”"
            )
            : draft.name
    }
}
