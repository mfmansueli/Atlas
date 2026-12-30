//
//  PromotedPurchasesSampleData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Lumen's promoted purchases for the DEBUG scenes (board 110).
@MainActor
enum PromotedPurchasesSampleData {
    static let appID = DebugFixtures.AppID.lumen
    static let annual = PromotedPurchaseOwner(kind: .subscription, id: DebugPricingCatalog.lumenAnnualID)
    static let monthly = PromotedPurchaseOwner(kind: .subscription, id: DebugPricingCatalog.lumenMonthlyID)
    static let lifetime = PromotedPurchaseOwner(kind: .inAppPurchase, id: DebugPricingCatalog.lumenLifetimeID)

    /// Kept: a scene is made again on every render.
    static let annualFile = DebugPromotedPicture.annual.file(appID: appID)
    static let nightFile = DebugPromotedPicture.night.file(appID: appID)
    static let journalFile = DebugPromotedPicture.journal.file(appID: appID)

    static func purchase(_ owner: PromotedPurchaseOwner) -> PromotedPurchaseChangeBuilder.Purchase {
        PromotedPurchaseChangeBuilder.Purchase(owner: owner, name: name(of: owner))
    }

    static func name(of owner: PromotedPurchaseOwner) -> String {
        switch owner {
        case annual: "Lumen Plus Annual"
        case monthly: "Lumen Plus Monthly"
        default: "Lumen Lifetime"
        }
    }

    private static func text(of owner: PromotedPurchaseOwner) -> PurchaseVersion.Text {
        let detail = switch owner {
        case annual: "Everything, for a year"
        case monthly: "Everything, month by month"
        default: "Pay once, keep it"
        }
        return PurchaseVersion.Text(name: name(of: owner), detail: detail)
    }

    private static func picture(of owner: PromotedPurchaseOwner) -> DebugPromotedPicture {
        switch owner {
        case annual: .annual
        case monthly: .monthly
        default: .lifetime
        }
    }

    static func version(_ owner: PromotedPurchaseOwner, number: Int = 1, state: String, picture: DebugPromotedPicture? = nil) -> PurchaseVersion {
        let picture = picture ?? Self.picture(of: owner)
        return PurchaseVersion(
            id: "\(owner.id).version.\(number)", number: number, state: state,
            pictures: [PurchasePicture(
                id: "\(owner.id).picture.\(number)", fileName: picture.fileName, assetToken: picture.fileName, templateURL: picture.url.absoluteString,
                delivery: "COMPLETE"
            )],
            texts: ["en-US": text(of: owner)]
        )
    }

    /// Annual before it's promoted: its texts are on the App Store, and it
    /// has no picture.
    static let draftOfAnnual = PurchaseVersion(
        id: "\(annual.id).version.1", number: 1, state: "APPROVED", pictures: [], texts: ["en-US": text(of: annual)]
    )

    static func promotion(_ owner: PromotedPurchaseOwner, _ review: PromotedPurchase.Review = .approved) -> PromotedPurchase {
        PromotedPurchase(id: "promotion.\(owner.id)", owner: owner, name: name(of: owner), review: review)
    }

    /// On the App Store, in this order.
    static func live(_ owners: [PromotedPurchaseOwner]) -> PromotedPurchasesContent {
        PromotedPurchasesContent(
            promotions: owners.map { promotion($0) },
            versions: Dictionary(uniqueKeysWithValues: owners.map { ($0.key, [version($0, state: "APPROVED")]) })
        )
    }

    /// `content` with `owner` at `review`, its only version at `state`.
    static func content(
        _ owner: PromotedPurchaseOwner, review: PromotedPurchase.Review, state: String, others: [PromotedPurchaseOwner] = []
    ) -> PromotedPurchasesContent {
        var content = live(others)
        content.promotions.insert(promotion(owner, review), at: 0)
        content.versions[owner.key] = [version(owner, state: state)]
        return content
    }

    static func add(_ owner: PromotedPurchaseOwner, picture: PromotedPictureFile?) -> PendingChange {
        PromotedPurchaseChangeBuilder.add(purchase(owner), picture: picture, appID: appID)
    }

    static func stop(_ owner: PromotedPurchaseOwner) -> PendingChange {
        PromotedPurchaseChangeBuilder.stop(purchase(owner), promotionID: "promotion.\(owner.id)", appName: "Lumen", appID: appID)
    }

    static func order(_ owners: [PromotedPurchaseOwner], before: [PromotedPurchaseOwner]) -> PendingChange {
        PromotedPurchaseChangeBuilder.order(owners.map(purchase), before: before.map(purchase), appID: appID)
    }

    static func run(_ step: PromotedPictureRun.Step, pictures: Int, for owner: PromotedPurchaseOwner = annual) -> PromotedPictureRun {
        let made: [(PromotedPictureFile?, String)] = [
            (nightFile, "A moon over a quiet night"), (annualFile, "Lumen’s moon in violet"), (journalFile, "A closed journal"),
        ]
        return PromotedPictureRun(
            key: PromotedPictureRun.Key(appID: appID, owner: owner), purchaseName: name(of: owner), productID: "lumen.\(owner.id)", client: "Claude Code",
            startedAt: Date(timeIntervalSince1970: 1_798_500_000), step: step,
            pictures: made.prefix(pictures).compactMap { file, idea in
                file.map { PromotedPictureProposal(file: $0, idea: idea, arrivedAt: Date(timeIntervalSince1970: 1_798_500_100)) }
            }
        )
    }

    /// One Apple hasn't approved: listed, off.
    static let family = PricingProduct(
        id: "6450100009", name: "Lumen Plus Family", productID: "lumen.plus.family", period: .oneYear, isInAppPurchase: false,
        reviewState: "Waiting for Review", stateCode: "WAITING_FOR_REVIEW", basePrice: Decimal(string: "59.99")
    )

    /// Enough purchases for Apple's 20.
    static let themes: [PricingProduct] = (1...18).map { number in
        PricingProduct(
            id: "64502000\(number + 10)", name: "Lumen Theme \(number)", productID: "lumen.theme.\(number)", isInAppPurchase: true,
            inAppPurchaseType: "Non-consumable", reviewState: "Approved", stateCode: "APPROVED", basePrice: Decimal(string: "1.99")
        )
    }

    static var full: PromotedPurchasesContent {
        var content = live([annual, lifetime, monthly])
        for theme in themes.prefix(17) {
            let owner = PromotedPurchaseOwner(product: theme)
            content.promotions.append(PromotedPurchase(id: "promotion.\(owner.id)", owner: owner, name: theme.name, review: .approved))
            content.versions[owner.key] = [PurchaseVersion(
                id: "\(owner.id).version", number: 1, state: "APPROVED",
                pictures: [PurchasePicture(
                    id: "\(owner.id).picture", fileName: "theme.png", templateURL: DebugPromotedPicture.journal.url.absoluteString, delivery: "COMPLETE"
                )],
                texts: ["en-US": PurchaseVersion.Text(name: theme.name, detail: "A look for your journal")]
            )]
        }
        return content
    }
}
#endif
