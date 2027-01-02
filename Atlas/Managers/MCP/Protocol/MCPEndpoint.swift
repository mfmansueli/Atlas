//
//  MCPEndpoint.swift
//  Atlas
//

import Foundation

/// Where the MCP server listens and what it calls itself.
enum MCPEndpoint {
    static let host = "127.0.0.1"
    static let defaultPort: UInt16 = 47321
    static let path = "/mcp"
    /// Where a client trades a pairing code for its token.
    static let pairingPath = "/mcp/pair"
    /// The stdio bridge's name, in the app bundle's `Contents/MacOS`.
    static let bridgeName = "atlas-mcp"
    /// The name assistants show for the server, as in `mcp__atlas__…`.
    static let serverName = "atlas"

    /// Where Screenshot Autopilot's captures are uploaded: `POST
    /// /autopilot/<run token>` with the PNG as the body.
    static let autopilotPath = "/autopilot/"

    /// A run's upload link.
    static func autopilotUploadURL(port: UInt16, token: String) -> String {
        "http://\(host):\(port)\(autopilotPath)\(token)"
    }

    /// Where a product page's screens captured again are uploaded (Make
    /// Screenshots for This Page): `POST /page-shots/<run token>` with the
    /// PNG as the body.
    static let pageShotsPath = "/page-shots/"

    static func pageShotsUploadURL(port: UInt16, token: String) -> String {
        "http://\(host):\(port)\(pageShotsPath)\(token)"
    }

    /// Where an In-App Event's card or details page file is uploaded:
    /// `POST /event-artwork/<token>/<app ID>?name=<file name>` with the
    /// image or video as the body.
    static let eventArtworkPath = "/event-artwork/"

    /// An app's event art upload link, for this launch.
    static func eventArtworkUploadURL(port: UInt16, token: String, appID: String) -> String {
        "http://\(host):\(port)\(eventArtworkPath)\(token)/\(appID)"
    }

    /// Where a screenshot file for a set is uploaded (screenshots by hand):
    /// `POST /screenshot-file/<token>/<app ID>?name=<file name>` with the
    /// PNG or JPEG as the body.
    static let screenshotFilePath = "/screenshot-file/"

    static func screenshotFileUploadURL(port: UInt16, token: String, appID: String) -> String {
        "http://\(host):\(port)\(screenshotFilePath)\(token)/\(appID)"
    }

    /// Where an App Preview video for the version is uploaded (App Previews
    /// by hand): `POST /app-preview-file/<token>/<app ID>?name=<file name>`
    /// with the MOV, MP4 or M4V as the body.
    static let appPreviewFilePath = "/app-preview-file/"

    static func appPreviewFileUploadURL(port: UInt16, token: String, appID: String) -> String {
        "http://\(host):\(port)\(appPreviewFilePath)\(token)/\(appID)"
    }

    /// The review screenshot upload link: a subscription's or in-app
    /// purchase's App Review screenshot for `propose_purchase_review_screenshot`.
    static let reviewScreenshotPath = "/review-screenshot/"

    static func reviewScreenshotUploadURL(port: UInt16, token: String, appID: String) -> String {
        "http://\(host):\(port)\(reviewScreenshotPath)\(token)/\(appID)"
    }

    /// Where an encryption declaration's document goes first:
    /// `/encryption-document/<token>/<app>?name=<file name>`.
    static let encryptionDocumentPath = "/encryption-document/"

    static func encryptionDocumentUploadURL(port: UInt16, token: String, appID: String) -> String {
        "http://\(host):\(port)\(encryptionDocumentPath)\(token)/\(appID)"
    }

    /// Where a promoted purchase's picture is uploaded (board 110): `POST
    /// /promoted-picture/<token>/<app ID>?name=<file name>` with the JPG or
    /// PNG as the body.
    static let promotedPicturePath = "/promoted-picture/"

    static func promotedPictureUploadURL(port: UInt16, token: String, appID: String) -> String {
        "http://\(host):\(port)\(promotedPicturePath)\(token)/\(appID)"
    }

    static func url(port: UInt16) -> String {
        "http://\(host):\(port)\(path)"
    }

    /// The stdio bridge Claude Code, Claude Desktop and Codex launch, inside
    /// this app.
    static var bridgePath: String {
        Bundle.main.bundleURL.appending(path: "Contents/MacOS/\(bridgeName)").path(percentEncoded: false)
    }

    /// "127.0.0.1:47321", as Settings shows it.
    static func address(port: UInt16) -> String {
        "\(host):\(port)"
    }

    /// How to write what the person reads on a card (mcp-copy-changes §2),
    /// right after the instructions' second sentence.
    static let voice = """
    Everything you write for the person (titles, why, details, review themes, notes) is shown on a card in Atlas, so \
    write it the way Atlas writes: short, plain, second person, result first. Titles: what changes, at most 8 words \
    ("Lifetime: $79.99 → $59.99"). Why: the strongest evidence, one sentence, one number, at most 110 characters \
    ("9 of your last 220 reviews call it too expensive."). Everything else goes in details. Don't describe yourself or \
    how you worked ("I analysed…", "Claude found…"); say what you found. Words: suggestion, push, Review & Push, price test. Never: \
    simply, just, easily, seamlessly, powerful, leverage, magic, please, successfully, "!". Round numbers people read; \
    exact ones in details.
    """

    /// What `initialize` tells the assistant about the server.
    static let instructions = """
    Atlas manages the App Store Connect data of the person's apps: store listings, subscription prices \
    and app information. Read with the list_ and get_ tools. \(voice) Change things with the propose_ tools: each \
    proposal is validated like a manual edit and queued in Atlas, where the person reviews and pushes \
    it. You can't push: the person does, and only their own Reply Automatically rule sends a review reply by itself. When a proposal is \
    refused, the reason says how to fix it. To find what App Review may reject (store texts, subscription terms, \
    links, age rating, China mainland's declarations, the project's sign-in and permissions), start with \
    get_review_risks: each risk names its guideline and the propose_ tool that fixes it; confirm or clear the \
    project checks with report_review_risk. Read only what you need: whole answers can outgrow what you take in at \
    once, so get_listing takes locales and fields (e.g. fields: ["whatsNew"]) and get_in_app_events takes eventId \
    and include. \(StoreTextRules.summary) \(NativeTranslationFlow.instructions) Screenshot Autopilot runs are driven by you: once the person \
    starts one, call get_capture_plan, then next_step after each step until it says done. A simulator this Mac \
    lacks while its runtime is installed, Atlas makes itself (next_step waits meanwhile): report a device with \
    affectsDevice only when its runtime is missing. When the app's \
    screens change outside a run, send new ones with propose_screens and new steps, sample data or setup \
    commands with update_capture_plan: they wait for the person in the next plan. When only some captures no \
    longer show the app as it is (texts rewritten in a language, a redesigned screen), don't send the person back \
    to Autopilot: ask to redo just those with request_recapture (and a product page's with \
    request_page_recapture), even when no Autopilot run was saved (the run is then made from the captures the \
    set uses), or mark them out of date with mark_captures_stale; the person accepts, and \
    get_capture_plan and next_step then ask only for those. To change one language's set by hand, read it with \
    get_screenshot_context's locale and displayType, then propose a file with propose_screenshot_file, screenshots to \
    delete with propose_screenshot_removal or a new order with propose_screenshot_order: each waits on its language \
    page for the person. Before you suggest keywords, read get_keyword_facts: what was counted among the apps Apple's \
    public search shows for each word in one country. Say what was counted (apps, ratings, words in the name), never \
    ranking, position, difficulty, easy, hard, competition or volume, and no popularity number: Atlas adds Apple's own \
    score to the card. To find what to improve, read \
    the get_analytics_ tools (the funnel from impression to paid subscriber, where it's weak, subscriptions), \
    propose the fix, and say why with add_finding; never quote a rate marked tooFewToTell, skip what \
    get_analytics_changes still measures, order fixes by impact (blocks App Review, then revenue, reach, polish) and \
    give a bound when a count is 0. Asked for a grow plan, send up to 5 steps by impact with propose_plan; asked to \
    change the app's code, work only on the branch Atlas names and end with report_app_change. After release, read \
    the reviews with get_reviews, suggest a reply to each in the reviewer's own language with \
    propose_review_replies and group what people write about with propose_review_themes: the person sends every \
    reply, you never do. In-App Event texts, retention messages and review replies have their own rules (no prices \
    or offers in events and retention messages, no marketing in replies), in their tools and get_ results' \
    textRules; a text that breaks one is refused. For In-App Events, read get_in_app_events (it leaves out \
    mediaDetails and design unless you ask with include; eventId reads one event); propose a new one with \
    propose_in_app_event, write the missing languages with propose_event_texts, and change texts a language \
    already has with its revise: true and why (only the texts you send change; the person sees what changed). An \
    event goes to App Review only with a deep link: set a \
    draft's deep link, purpose, priority or primary language with propose_event_details (its missingForReview says \
    what's left), and move dates that have passed, which App Store Connect refuses, with its publishStart, eventStart \
    and eventEnd (leave App Review up to 2 days before the card shows: reviewWarnings); dates the person queued \
    themselves stay, and yours wait beside them as a suggestion. Whenever you propose a \
    deep link (there or in propose_in_app_event), check in the project that \
    the app opens it on that event and report it with report_deep_link_check; a check made before the event's \
    dates moved is marked stale in get_in_app_events (deepLinkCheck.stale): check it again. Withdraw your own \
    suggestions that went stale: event texts and revisions with withdraw_event_texts, suggest_fields' ones with \
    withdraw_suggestion (or send the field again with suggest_fields to replace yours, or to give it a new reason). \
    Make an event's card (16:9) and details page (9:16) with \
    render_event_artwork (an HTML page, or an image or video loop sent to get_in_app_events' artworkUpload link), \
    which shows it under the event's text and checks it against Apple's rules, then queue it with \
    propose_event_artwork, for the primary language unless a language needs art of its own (the others show the \
    primary's): the person accepts it and pushes it. When the person asked for an event's artwork in Atlas \
    (Make the Artwork), read get_event_artwork_brief and send each concept with propose_event_artwork_concept: the \
    person chooses one there. For featuring nominations (what Apple's editors read about a launch, new \
    features or new content, weeks ahead), read get_nominations, suggest one or changes to a draft with \
    propose_nomination (links go in its supplementalMaterialsUris, never the description) and ask to submit or \
    archive with propose_nomination_submit and propose_nomination_archive: the person accepts and confirms each, \
    you never submit, and never promise featuring. For custom product pages, read get_product_pages; suggest a whole page with \
    propose_product_page (who it's for, its evidence from Analytics, the reviews or the approved version's keywords, \
    keywords no other page uses, promotional text in each language, the screens' order) and texts for a page's \
    languages with propose_product_page_texts: the person accepts each, and pushing, submitting and making a page \
    visible are theirs. When the person asked for a page's own screenshots (Make Screenshots for This Page), read \
    get_page_screenshots and send the plan with propose_page_screenshots: the default set's screens in the page's \
    order and a caption for each in every language; Atlas lays them out. When its look is claudeDesign, send three \
    looks with propose_page_look; when it has recapture, capture the screens that should show something else in the \
    Simulator and name each with report_page_capture. To A/B test the header or search results image (Product \
    Page Optimization), read get_page_tests (the app's tests, what each placement can be tested with, results aren't \
    in the API) and propose one with propose_page_test, its reason and evidence: one placement, one treatment (the \
    Autopilot run's variant, asked for when there's none, or an image in the app's library); App Store Connect runs \
    one test at a time, so a test that isn't over refuses it. The person creates it from Review & Push; a draft in \
    the way can be proposed for deletion (action: deleteDraft). When a release needs a new App Store version, read \
    get_app_versions and propose it with propose_app_version (the project's MARKETING_VERSION is a good number); \
    App Store Connect creates it when the person pushes. When a release changes what a subscription or in-app \
    purchase unlocks, update its Review Notes for App Review in the same task: get_in_app_review_notes, then \
    propose_in_app_review_note. When the project's prices change (StoreKit product IDs, a .storekit file, the \
    paywall, a price constant), compare them with get_app_price_and_availability, get_subscriptions and get_prices \
    and propose the difference with propose_prices, propose_subscription, propose_app_price or \
    propose_availability, with file and line as evidence. Offers the project's code uses (a promotional offer's \
    identifier, a win-back offer, an offer code or custom code the app or its marketing names) are read from \
    get_subscriptions' promotionalOffers, winBackOffers and offerCodes and proposed with \
    propose_promotional_offer, propose_win_back_offer and propose_offer_code (also to change a promotional \
    offer's prices, a win-back offer's eligibility, dates or priority, or to delete or deactivate one); a new \
    subscription still queued by propose_subscription takes them too, pushed after it; an in-app purchase's \
    offer codes, in get_subscriptions' inAppPurchases, with propose_in_app_purchase_offer_code. Which plan of a \
    group is above another (get_subscriptions' level) is propose_subscription_levels. \
    Purchases people can buy from App Store search and the app's page are promoted purchases: read \
    get_promoted_purchases, then propose_promoted_purchase (up to 20, approved ones, each with its own 1024 × 1024 \
    picture from render_promoted_picture), propose_promoted_picture, propose_promoted_order or \
    propose_stop_promoting; the person accepts each in Pricing → Promoted. \
    For prices in many countries at once, propose_prices takes territories (codes, a region, a currency, \
    suggested, setByYou, automatic or all, with except) and one price, automatic: true, acceptSuggestions or \
    withdraw; get_prices and get_price_points read any country with its price in US dollars, and \
    propose_price_schedule sets when a product's queued prices start (propose_prices and propose_app_price take the \
    day as startDate too). Before proposing a price, read get_prices' \
    howSure and evidence for those countries: never send a confidence above its howSure (Atlas refuses it), and \
    with no sales yet a price stands on purchasing power alone, so it's Not very sure; get_price_history has earlier \
    changes and their results, get_offer_results what each trial or offer did (small counts come as a bound with \
    tooFew, never 0%). propose_price_test suggests a 28-day price test in one region as a card the person \
    starts, and get_price_tests reads running and finished ones; you never start, change or end a test. \
    propose_ways_to_pay suggests paying a year monthly for 12 months, or lower prices for groups; read \
    get_subscriptions with waysToPay: true first, and never promise money. \
    get_queued_changes lists what waits in \
    Review & Push, and withdraw_changes takes back your own. \
    App Compliance answers (trader status, ICP Filing Number, \
    China mainland's AI content filing and Security Assessment, medical device) are suggested with get_compliance \
    and propose_compliance_answers; the person accepts each and enters it in App Store Connect. \
    Only stopping sales in China mainland becomes a change in Review & Push. The tags Apple gives an app in the \
    United States (App Tags) are read with get_app_tags; when the app doesn't do what one says, suggest hiding it with \
    propose_app_tag: never the last one shown, and never for how it performs, since Apple gives no such data. Export compliance comes from the code's \
    use of encryption: get_export_compliance, then propose_export_compliance queues the build's answer and any \
    encryption declaration, with its document, in Review & Push. The app's own license agreement, its countries or Apple's \
    standard one again are suggested with propose_license_agreement, copied from the terms the project publishes. \
    Once the export compliance answer is settled, its key in the app \
    target (get_export_compliance's infoPlistKey.expected) answers it for every build: when you add it in the \
    project, or find it there, report it with report_encryption_key; never push or upload. Submitting a version for App Review and releasing it are the \
    person's: everything goes to App Review from one Submit sheet, with the version or without one. Read where it \
    stands with get_release (phase, builds, What's New, phased release, submissions, readyItems, possibleActions) and \
    propose submit (build, release type, phased release, encryption, itemIds), release, \
    pause, resume or complete the phased release, cancel the submission or resubmit with propose_release_action, \
    with a reason; it waits on the version card until the person confirms it: the tools only ever queue changes. App \
    Review's rejection message isn't in the API: ask the person for it. list_proposals lists yours too; withdraw them \
    with withdraw_release_action or withdraw_suggestion and the rp- id. \
    To decide what to work on, read get_overview (one app at a glance) and get_settings (what the person lets \
    assistants suggest, Pro, the translation source language and glossary); get_push_history says what was pushed \
    and what Apple refused, and get_analytics_changes what each pushed change did (never claim one worked while it's \
    measuring or tooFewToTell). How Atlas suggests prices is the person's setting: read get_pricing_strategy and \
    suggest another mode or strategy with propose_pricing_strategy; it waits as a card in Pricing. A reply already \
    published can be replaced: propose_review_replies with replace: true and a why; the person sends it, and Reply \
    Automatically never replaces one. get_listing and get_store_page take platform and older versions; \
    propose_listing_text's addLanguages adds a language with its texts, waiting for the person's Accept. \
    Files no page uses in the App Asset Library (get_asset_library) can be suggested for deletion with \
    propose_asset_library_cleanup; a ready In-App Event can be suggested for App Review on its own with \
    propose_event_submission, a product page's submit, cancel or new version with propose_page_review_action, and \
    Billing Grace Period with propose_grace_period: each waits for the person, who deletes, submits or turns it on. \
    When the app is shared somewhere (a newsletter, a post, a podcast), read get_campaign_links and suggest a link for \
    that place with propose_campaign_link: the person makes and copies it, and a link without a number is never 0. \
    propose_captions takes kicker and locale "all"; propose_template can go back to a version (restoreVersion) or \
    switch starters (starter). Always tell the person what you couldn't see.
    """
}
