//
//  SubscriptionOfferRules.swift
//  Atlas
//

import Foundation

/// App Store Connect's limits for promotional offers, win-back offers and
/// offer codes, and the checks their names, identifiers and custom codes
/// share. Reference names and identifiers are only seen by the developer;
/// a custom code is what customers type, so it also follows App Review's
/// text rules that apply to it (no other platforms, betas or placeholders).
enum SubscriptionOfferRules {
    static let nameLength = 64
    static let identifierLength = 64
    static let customCodeLength = 64
    /// Active promotional offers, and active offer codes, per subscription.
    static let activePerSubscription = 10
    /// Active offer codes of all of an app's in-app purchases together.
    static let activeInAppPurchaseCodesPerApp = 10
    /// What Atlas refuses outside of, for a custom code's redemptions and
    /// one batch of one-time codes. Apple's Help names narrower numbers
    /// (`OfferCodeEnvironment.usualBatch`, `customCodeRedemptions`) that its
    /// API doesn't document: those only warn (`SubscriptionOfferCaution`).
    static let numberOfCodes = 1...1_000_000
    /// Redemptions one custom code takes at a time, by Apple's Help.
    static let customCodeRedemptions = 25000
    /// How long codes last at most, by Apple's Help.
    static let codeMonths = 6
    /// `customerEligibilityPaidSubscriptionDurationInMonths`: 1 to 24
    /// months, or 3, 4 or 5 years.
    static let paidMonths = Array(1...24) + [36, 48, 60]
    /// `customerEligibilityTimeSinceLastSubscribedInMonths`.
    static let sinceMonths = 1...24
    /// `customerEligibilityWaitBetweenOffersInMonths`.
    static let waitMonths = 2...24
    /// The fewest days a win-back offer runs, its first and last included.
    static let winBackDays = 3

    /// The name trimmed; problems for an empty or too long one.
    static func nameProblems(_ name: String, label: String) -> [SubscriptionOfferProblem] {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return [.missingName(label)] }
        return trimmed.count > nameLength ? [.nameTooLong(label, limit: nameLength)] : []
    }

    /// Letters, digits, `_` and `.`, up to 64.
    static func isValidIdentifier(_ identifier: String) -> Bool {
        guard !identifier.isEmpty, identifier.count <= identifierLength else { return false }
        return identifier.unicodeScalars.allSatisfy { scalar in
            scalar.isASCII && (CharacterSet.alphanumerics.contains(scalar) || scalar == "_" || scalar == ".")
        }
    }

    /// An identifier from a name: "Half price for 3 months" →
    /// `half_price_for_3_months`.
    static func identifier(from name: String) -> String {
        let folded = name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX")).lowercased()
        var slug = ""
        for scalar in folded.unicodeScalars {
            if scalar.isASCII, CharacterSet.alphanumerics.contains(scalar) {
                slug.unicodeScalars.append(scalar)
            } else if !slug.isEmpty, !slug.hasSuffix("_") {
                slug.append("_")
            }
        }
        while slug.hasSuffix("_") { slug.removeLast() }
        return String(slug.prefix(identifierLength))
    }

    /// A custom code as customers type it: uppercase letters and digits.
    static func customCode(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }

    static func customCodeProblems(_ code: String, taken: Set<String>) -> [SubscriptionOfferProblem] {
        let valid = !code.isEmpty && code.count <= customCodeLength
            && code.unicodeScalars.allSatisfy { $0.isASCII && CharacterSet.alphanumerics.contains($0) }
        guard valid else { return [.invalidCustomCode] }
        var problems: [SubscriptionOfferProblem] = []
        if taken.contains(code) { problems.append(.customCodeTaken(code)) }
        let issues = StoreTextGuidelineCheck.issues(in: code, kinds: [.otherPlatform, .prerelease, .placeholder, .kidsTerms])
        problems += issues.map { .customCodeGuideline($0.message) }
        return problems
    }

    /// The first day a win-back offer can start: the day after today.
    static func earliestWinBackStart(today: Date) -> Date {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: today)
        return calendar.date(byAdding: .day, value: 1, to: start) ?? start
    }

    /// Problems for a win-back offer that isn't live yet: it starts the day
    /// after today or later, and runs for three days or more.
    static func winBackDateProblems(start: Date, end: Date?, today: Date) -> [SubscriptionOfferProblem] {
        var problems: [SubscriptionOfferProblem] = []
        let calendar = Calendar.current
        let first = calendar.startOfDay(for: start)
        if first < earliestWinBackStart(today: today) { problems.append(.startsTooSoon) }
        guard let end else { return problems }
        let days = calendar.dateComponents([.day], from: first, to: calendar.startOfDay(for: end)).day ?? 0
        if days < 1 {
            problems.append(.endsBeforeStart)
        } else if days + 1 < winBackDays {
            problems.append(.tooShort(days: winBackDays))
        }
        return problems
    }

    /// Whether `day` is further away than Apple's Help says codes last.
    static func isPastCodeMonths(_ day: Date, today: Date) -> Bool {
        let calendar = Calendar.current
        guard let limit = calendar.date(byAdding: .month, value: codeMonths, to: calendar.startOfDay(for: today)) else { return false }
        return calendar.startOfDay(for: day) > limit
    }
}
