//
//  SampleText.swift
//  Atlas
//

import Foundation

/// Every sentence only the Sample App says (README-DS §29): what a page's
/// words become when nothing reaches Apple.
enum SampleText {
    // MARK: - The mark

    static let mark = String(localized: "Sample", comment: "kind:badge")
    static let madeUp = String(localized: "Made-up data", comment: "kind:label")
    static let markSpoken = String(localized: "Sample app, made-up data", comment: "kind:accessibility-label")
    static let cardTooltip = String(localized: "Sample app  ⌘K", comment: "kind:tooltip")
    static let menuTitle = String(localized: "Sample App", comment: "kind:section-title")

    static func cardSpoken(appName: String) -> String {
        String(localized: "Sample app: \(appName). Made-up data. Nothing here reaches Apple. App menu", comment: "kind:accessibility-label")
    }

    // MARK: - Getting in and out

    static let tryIt = String(localized: "Try a Sample App", comment: "kind:button")
    static let noKeyYet = String(localized: "No key yet?", comment: "kind:label")
    static let backToSample = String(localized: "Back to Sample App", comment: "kind:button")
    static let connect = String(localized: "Connect Your Account…", comment: "kind:button")
    static let startOver = String(localized: "Start Over", comment: "kind:button")
    static let close = String(localized: "Close Sample App", comment: "kind:menu-item")
    static let open = String(localized: "Open Sample App", comment: "kind:menu-item")
    static let startedOver = String(localized: "Lumen Journal is back to how it started.", comment: "kind:toast")

    // MARK: - Overview and the sheets' footer

    static let overviewSubtitle = String(localized: "Sample app. Nothing here reaches Apple.", comment: "kind:label")
    static let nothingReachesApple = String(localized: "Sample app. Nothing reaches Apple.", comment: "kind:label")

    // MARK: - Push

    static let emptyReview = String(localized: "Everything in the sample is pushed.", comment: "kind:empty-state")
    static let nothingSent = String(localized: "Nothing was sent to Apple", comment: "kind:section-title")
    static let skipping = String(localized: "Skipping App Store Connect", comment: "kind:label")
    static let skippingDetail = String(localized: "In your own app, the changes go there in this step.", comment: "kind:label")

    static func trying(_ count: Int) -> String {
        count == 1
            ? String(localized: "Trying 1 change…", comment: "kind:label")
            : String(localized: "Trying \(count) changes…", comment: "kind:label")
    }

    static func done(_ count: Int) -> String {
        count == 1
            ? String(localized: "In the sample, it shows as pushed. In your own app, it’d be in App Store Connect now.", comment: "kind:label")
            : String(localized: "In the sample, they show as pushed. In your own app, they’d be in App Store Connect now.", comment: "kind:label")
    }

    static let activitySubtitle = String(
        localized: "What you pushed in the sample. Restoring puts the old values in Review & Push.", comment: "kind:label"
    )

    // MARK: - App Review

    static func submitted(_ count: Int) -> String {
        count == 1
            ? String(localized: "Submitted in the sample. Nothing was sent to Apple.", comment: "kind:toast")
            : String(localized: "Submitted \(count) in the sample. Nothing was sent to Apple.", comment: "kind:toast")
    }

    static let submittedAgain = String(localized: "Submitted again in the sample. Nothing was sent to Apple.", comment: "kind:toast")
    static let pageSubmitted = String(localized: "The page is submitted in the sample. Nothing was sent to Apple.", comment: "kind:toast")
    static let approved = String(localized: "Approved in the sample. Nothing changes on the App Store.", comment: "kind:toast")
    static let released = String(localized: "Released in the sample. Nothing changes on the App Store.", comment: "kind:toast")

    static func waitingTitle(_ version: String) -> String {
        String(localized: "\(version) is waiting for an answer", comment: "kind:section-title")
    }

    static let waitingDetail = String(
        localized: "Nobody at Apple gets it. Choose the answer you want to see.", comment: "kind:label"
    )
    static let showRejection = String(localized: "Show a Rejection", comment: "kind:button")
    static let showApproval = String(localized: "Show an Approval", comment: "kind:button")

    static func inThisReview(_ count: Int) -> String {
        count == 1
            ? String(localized: "1 thing you submitted", comment: "kind:label")
            : String(localized: "\(count) things you submitted", comment: "kind:label")
    }

    /// App Review's message, in the Submit sheet after Show a Rejection.
    static func rejectionMessage(_ subscription: String) -> String {
        String(
            localized: "“We couldn’t find where to buy \(subscription).” Made up for the sample.",
            comment: "kind:description · Submit sheet’s note, a rejected version in the Sample App; the subscription’s name"
        )
    }

    static let reasonInYourApp = String(
        localized: "In your own app, Apple’s message says why.", comment: "kind:description · Submit sheet, a rejected item in the Sample App"
    )

    static let seeOrCancel = String(localized: "See them, or cancel the submission", comment: "kind:label")

    static func submittedWith(_ version: String) -> String {
        String(localized: "Submitted with \(version), in the sample", comment: "kind:label")
    }

    // MARK: - Product pages

    static let pageWaiting = String(localized: "Waiting for an answer.", comment: "kind:label")
    static let pageApproved = String(localized: "Approved in the sample, and visible.", comment: "kind:label")
    static let pageApprovedDetail = String(localized: "In your own app, people could open it now.", comment: "kind:label")
    static let pageRejected = String(localized: "Rejected in the sample.", comment: "kind:label")
    static let nothingHereReachesApple = String(localized: "Nothing here reaches Apple.", comment: "kind:label")

    // MARK: - Things that need the person's own app

    static let needsAssistant = String(
        localized: "The suggestions here came with the sample. To write new ones, Autopilot needs an assistant.", comment: "kind:toast"
    )
    static let assistantsButton = String(localized: "AI Assistants…", comment: "kind:button")

    static func notInConnect(_ appName: String) -> String {
        String(localized: "\(appName) isn’t in App Store Connect. With your own app, this opens its page there.", comment: "kind:toast")
    }

    static func notOnTheStore(_ appName: String) -> String {
        String(localized: "\(appName) isn’t on the App Store. With your own app, this opens its page there.", comment: "kind:toast")
    }

    static func noWebsite(_ appName: String) -> String {
        String(localized: "\(appName) has no website. With your own app, this opens the link.", comment: "kind:toast")
    }

    /// What an assistant is called while the sample shows, whichever one
    /// the person has.
    static let yourAssistant = String(localized: "your assistant", comment: "kind:other · inside a sentence: Ask your assistant")
    static func replied(_ day: String) -> String {
        String(localized: "You replied \(day), only in the sample.", comment: "kind:label")
    }

    static let nothingToRefresh = String(localized: "Nothing to refresh. The sample only changes when you change it.", comment: "kind:toast")
    static let refreshTooltip = String(localized: "The sample doesn’t change on its own", comment: "kind:tooltip")
    static let hasReports = String(
        localized: "The sample already has its reports. For your own app, Apple makes them in 1 to 2 days.", comment: "kind:toast"
    )
    static let partOfSample = String(localized: "Part of the sample", comment: "kind:status · Reports from Apple")
    static let noReportsAsked = String(localized: "The sample doesn’t ask Apple for reports.", comment: "kind:toast")

    // MARK: - Reviews

    static func repliesKept(_ count: Int) -> String {
        count == 1
            ? String(localized: "Reply kept in the sample. Nobody got it.", comment: "kind:toast")
            : String(localized: "Replies kept in the sample. Nobody got them.", comment: "kind:toast")
    }

    static let replyNote = String(localized: "Stays in the sample. You can edit or delete it later.", comment: "kind:label")
    static let autoReplyOn = String(localized: "Auto-Reply is on in the sample. Nobody gets a reply.", comment: "kind:toast")

    // MARK: - Settings

    static let accountsSubtitle = String(localized: "Your account and the sample app.", comment: "kind:description · Settings → Accounts, without an account")
    static let yourAccount = String(localized: "Your account", comment: "kind:section-title")
    static let noAccount = String(localized: "No account connected", comment: "kind:label")
    static let noAccountDetail = String(
        localized: "Connect with an App Store Connect key to see your own apps.", comment: "kind:description · Settings → Accounts"
    )
    static let sectionTitle = String(localized: "Sample app", comment: "kind:section-title")
    static let openNow = String(localized: "Open now", comment: "kind:pill")

    static func accountsDetail(_ appName: String) -> String {
        String(localized: "\(appName), with made-up data. Nothing here reaches Apple.", comment: "kind:description · Settings → Accounts, the sample app")
    }

    static let accountsFootnote = String(
        localized: "Your changes stay in the sample until you start over. After you connect, it’s in Help → Open Sample App.",
        comment: "kind:footnote · Settings → Accounts"
    )
    static let assistantsSeeOnlySample = String(
        localized: "Until you connect your account, an assistant sees only the sample app, marked as a sample.",
        comment: "kind:description · Settings → AI Assistants"
    )
    static let assistantsNeverSeeSample = String(
        localized: "Assistants see your own apps, never the sample.", comment: "kind:description · Settings → AI Assistants"
    )

    // MARK: - Atlas Pro

    static let everythingOpen = String(localized: "Everything is open in the sample app", comment: "kind:label · Settings → Atlas Pro")
    static let everythingOpenDetail = String(
        localized: "In your own apps, Free does it one at a time and Pro does it all at once.", comment: "kind:description · Settings → Atlas Pro"
    )
    static let planIsForYourApps = String(
        localized: "The sample app is free. A plan is for your own apps.", comment: "kind:description · the paywall, while the sample is open"
    )
    static let stay = String(localized: "Stay in the Sample", comment: "kind:button")

    // MARK: - The window

    static func windowTitle(_ appName: String) -> String {
        String(localized: "\(appName) (Sample)", comment: "kind:other · the window’s name, in the Window menu and Mission Control")
    }

    // MARK: - After Submit

    static let waitingShort = String(localized: "waiting for an answer", comment: "kind:tab · Store Page, after the version’s number")
    static let submittedShort = String(localized: "Submitted", comment: "kind:badge · sent with the version, in the sample")
    static let appPreviewSubmitted = String(localized: "App Preview · Submitted", comment: "kind:badge · in the sample")
    static let submitting = String(localized: "Submitting in the sample…", comment: "kind:loading · Submit sheet")

    /// "Submitted Nov 16", "Submitted today", "Submitted".
    static func submittedOn(_ date: Date?, now: Date, calendar: Calendar) -> String {
        guard let date else { return submittedShort }
        if calendar.isDate(date, inSameDayAs: now) {
            return String(localized: "Submitted today", comment: "kind:description · Submit sheet, a review’s day")
        }
        return String(localized: "Submitted \(ReviewText.day(date))", comment: "kind:description · Submit sheet, a review’s day, Nov 16")
    }

    static let textsSubmitted = String(
        localized: "These are the texts you submitted. To change one, cancel the submission first, or choose Apple’s answer in the Overview.",
        comment: "kind:description · Store Page’s version bar"
    )
    static let screenshotsSubmitted = String(
        localized: "These are the screenshots you submitted. To change one, cancel the submission first, or choose Apple’s answer in the Overview.",
        comment: "kind:banner · Screenshots"
    )
    static let onlyCopyright = String(
        localized: "Only Copyright can change now. To change the rest, cancel the submission first, or choose Apple’s answer in the Overview.",
        comment: "kind:banner · General page"
    )

    static func locked(_ version: String) -> String {
        String(
            localized: "\(version) is submitted. To change it, cancel the submission first, or choose Apple’s answer in the Overview.",
            comment: "kind:error · why the version’s texts and screenshots can’t change"
        )
    }

    static let pagePushedTitle = String(localized: "Pushed, only in the sample.", comment: "kind:banner · a custom product page")
    static let pagePushedDetail = String(localized: "Submit it when you’re ready.", comment: "kind:banner · a custom product page")
    static let pageRejectedDetail = String(
        localized: "In your own app, Apple’s message is in App Store Connect. Fix the page and submit it again.",
        comment: "kind:banner · a custom product page"
    )
    static let reviewShotPushed = String(
        localized: "Pushed in the sample. In your own app, you can replace it but not remove it.", comment: "kind:description · a review screenshot"
    )

    // MARK: - What an assistant would do

    static let changeAppNext = String(
        localized: "Your assistant changes a separate copy of the app’s code. You check it and upload the build.",
        comment: "kind:description · an open Overview row, a change to the app"
    )
    static let setUpServer = String(localized: "Set Up with Your Assistant…", comment: "kind:button")
}
