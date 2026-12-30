//
//  PromotedTestData.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
@testable import Atlas

/// Purchases, versions and pictures for the promoted purchase tests.
enum PromotedTestData {
    static let app = StoreApp(id: "app1", name: "Lumen", bundleID: "com.northpier.lumen", primaryLocale: "en-US")
    static let annual = PromotedPurchaseOwner(kind: .subscription, id: "s-annual")
    static let monthly = PromotedPurchaseOwner(kind: .subscription, id: "s-monthly")
    static let lifetime = PromotedPurchaseOwner(kind: .inAppPurchase, id: "p-lifetime")

    static let products = [
        PricingProduct(
            id: "s-annual", name: "Lumen Plus Annual", productID: "lumen.annual", period: .oneYear, isInAppPurchase: false, reviewState: "Approved",
            stateCode: "APPROVED", basePrice: Decimal(string: "39.99")
        ),
        PricingProduct(
            id: "s-monthly", name: "Lumen Plus Monthly", productID: "lumen.monthly", period: .oneMonth, isInAppPurchase: false, reviewState: "Approved",
            stateCode: "APPROVED", basePrice: Decimal(string: "4.99")
        ),
        PricingProduct(
            id: "p-lifetime", name: "Lumen Lifetime", productID: "lumen.lifetime", isInAppPurchase: true, inAppPurchaseType: "Non-consumable",
            reviewState: "Approved", stateCode: "APPROVED", basePrice: Decimal(string: "59.99")
        ),
        PricingProduct(
            id: "s-family", name: "Lumen Plus Family", productID: "lumen.family", period: .oneYear, isInAppPurchase: false,
            reviewState: "Waiting for Review", stateCode: "WAITING_FOR_REVIEW", basePrice: Decimal(string: "59.99")
        ),
    ]

    static func name(_ owner: PromotedPurchaseOwner) -> String {
        products.first { PromotedPurchaseOwner(product: $0) == owner }?.name ?? owner.id
    }

    static func purchase(_ owner: PromotedPurchaseOwner) -> PromotedPurchaseChangeBuilder.Purchase {
        PromotedPurchaseChangeBuilder.Purchase(owner: owner, name: name(owner))
    }

    static func promotion(_ owner: PromotedPurchaseOwner, _ review: PromotedPurchase.Review? = .approved) -> PromotedPurchase {
        PromotedPurchase(id: "promotion.\(owner.id)", owner: owner, name: name(owner), review: review)
    }

    static func picture(_ id: String) -> PurchasePicture {
        PurchasePicture(id: id, fileName: "\(id).png", assetToken: id, templateURL: "https://example.invalid/\(id)/{w}x{h}.{f}", delivery: "COMPLETE")
    }

    static func version(_ number: Int, _ state: String, picture: String? = nil, texts: [String: PurchaseVersion.Text] = [:]) -> PurchaseVersion {
        PurchaseVersion(id: "v\(number)", number: number, state: state, pictures: picture.map { [Self.picture($0)] } ?? [], texts: texts)
    }

    static func live(_ owners: [PromotedPurchaseOwner]) -> PromotedPurchasesContent {
        PromotedPurchasesContent(
            promotions: owners.map { promotion($0) },
            versions: Dictionary(uniqueKeysWithValues: owners.map { ($0.key, [version(1, "APPROVED", picture: "\($0.id).picture")]) })
        )
    }

    static func file(_ name: String = "annual.png") -> PromotedPictureFile {
        PromotedPictureFile(id: "file-\(name)", fileName: name, checksum: "sum-\(name)", byteCount: 1000)
    }

    /// A folder of its own, for one test.
    static func folder() -> PromotedPictureFolder {
        PromotedPictureFolder(root: FileManager.default.temporaryDirectory.appending(path: "PromotedPictureTests-\(UUID().uuidString)"))
    }

    /// A square with two colors; `corner` leaves rounded, see-through ones,
    /// or fills them with white.
    static func png(side: Int = 1024, corner: CGFloat = 0, cornersAreClear: Bool = true) -> Data {
        guard let context = CGContext(
            data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return Data() }
        let square = CGRect(x: 0, y: 0, width: side, height: side)
        if corner > 0, !cornersAreClear {
            context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
            context.fill(square)
        }
        context.addPath(CGPath(roundedRect: square, cornerWidth: corner, cornerHeight: corner, transform: nil))
        context.clip()
        context.setFillColor(CGColor(srgbRed: 0.4, green: 0.2, blue: 0.8, alpha: 1))
        context.fill(square)
        context.setFillColor(CGColor(srgbRed: 1, green: 0.9, blue: 0.5, alpha: 1))
        context.fillEllipse(in: square.insetBy(dx: CGFloat(side) / 3, dy: CGFloat(side) / 3))
        return context.makeImage().flatMap(ScreenshotPNG.data) ?? Data()
    }
}
