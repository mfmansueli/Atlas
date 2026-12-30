//
//  PromotedPurchasesDebugLaunch.swift
//  Atlas
//

#if DEBUG
import Foundation

/// The state a Promoted DEBUG scene opens in.
@MainActor
struct PromotedPurchasesDebugLaunch {
    var sheet: PromotedPurchaseSheet?
    /// What the person said about the app's code.
    var answer: PromotedAppSupport.Answer?
    /// The code is in the project, and the version on the App Store is
    /// still the one without it.
    var waitsForBuild = false
    /// Make the Picture…, as far as the scene shows it.
    var runs: [PromotedPictureRun] = []
    /// The picture chosen in the open sheet.
    var chosenPicture: (data: Data, fileName: String)?
}
#endif
