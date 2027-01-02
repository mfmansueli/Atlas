//
//  AnalyticsLoopDebugSetup.swift
//  Atlas
//

#if DEBUG
import Foundation

/// What a board 95–96 scene sets on the Analytics model: this Mac's
/// region and the ratings per storefront ("Is this you?"'s signs), the
/// details layers open, and the answer already given.
struct AnalyticsLoopDebugSetup {
    enum Answer {
        /// Leave Out pressed: the toast with Undo.
        case leaveOut(String)
        /// It's Real Traffic pressed: its toast.
        case keepIn(String)
        /// "Recalculating without Italy…".
        case recalculating(String)
        /// "Couldn't recalculate without Italy."
        case failed(String)
    }

    /// nil: no region matches (the scene doesn't use this Mac's own).
    var macRegion: String?
    var ratings = TerritoryRatings()
    var opensDetails = false
    /// The bar whose balloon is open, counted from the newest (0).
    var opensBar: Int?
    var answer: Answer?

    @MainActor
    func apply(to model: AnalyticsViewModel) {
        model.macRegion = macRegion
        model.territoryRatings = ratings
        model.opensLoopDetails = opensDetails
        model.opensChartDay = opensBar.flatMap { model.twoPath?.days.dropLast($0).last?.day }
        switch answer {
        case let .leaveOut(code):
            model.leaveOut(code)
        case let .keepIn(code):
            model.keepIn(code)
        case let .recalculating(code):
            model.recalculation = .recalculating(code)
        case let .failed(code):
            model.recalculation = .failed(code, period: model.funnel?.period)
        case nil:
            break
        }
    }
}
#endif
