//
//  PromotedPicturePrompt.swift
//  Atlas
//

import Foundation

/// What Make the Picture… asks the assistant for, and the rules
/// get_promoted_purchases and render_promoted_picture repeat: pictures
/// without a word in them, least of all a price. App Review rejects prices
/// in what the App Store shows, and the App Store writes the name and the
/// price next to the picture itself.
enum PromotedPicturePrompt {
    /// What the picture has to be.
    static let rules = [
        "1024 × 1024, a JPG or PNG in RGB, full bleed: no transparency, no rounded corners, no border, no shadow around it.",
        "No words, letters or numbers at all. Never a price, a currency sign, a discount, a trial length or the word free, in any "
            + "language: App Review rejects them, and the App Store writes the name and the price itself.",
        "It isn't the app icon, a logo, a screenshot or a device frame, and it can't be taken for the app icon.",
        "In search the App Store lays the app's icon over the lower left corner: keep that corner calm.",
    ]

    /// What makes one worth tapping.
    static let direction = [
        "One idea about what this purchase gives, that reads at 64 pixels: one clear subject, large, near the middle.",
        "Build it from the app's own world: its colors, shapes, scenes and materials, read in the project when there's one.",
        "Give it depth: a foreground, a subject and a background, one light, organic shapes, a little grain. No flat clip art, no "
            + "row of rounded bars, no stock gradient on its own.",
        "A picture that differs clearly from the app's other promoted purchases, so people can tell them apart.",
    ]

    /// Look before sending.
    static let selfCheck = "Render each with render_promoted_picture and look at both sizes it returns: does it read small, is the lower left "
        + "corner calm, is there any letter or number in it? Fix it before sending it."

    static func text(app: String, appID: StoreApp.ID, purchase: String, productID: String, detail: String?) -> String {
        let what = detail.map { "\n\nWhat it is: \($0)" } ?? ""
        return """
        Make \(PromotedPictureRun.expectedCount) pictures to choose from for “\(purchase)” (\(productID)), a purchase of \(app) (appId \(appID)) that \
        people will see in App Store search and on the app's page.\(what)

        1. Call get_promoted_purchases with includePictures: true to see the app's promoted purchases and their pictures, and read the app's look in the \
        project when there's one: colors, materials, scenes.
        2. Think of \(PromotedPictureRun.expectedCount) different ideas.
        \(direction.map { "   - \($0)" }.joined(separator: "\n"))
        3. Draw each as a full HTML page with inline CSS and SVG, 1024 × 1024. The rules:
        \(rules.map { "   - \($0)" }.joined(separator: "\n"))
        4. \(selfCheck)
        5. Send each with propose_promoted_picture: productId, the fileId and the idea in a few words. They arrive in Atlas, \
        where the person picks one. Nothing is pushed.
        """
    }
}
