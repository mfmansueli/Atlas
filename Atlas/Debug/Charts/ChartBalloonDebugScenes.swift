//
//  ChartBalloonDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The charts with a balloon open (`-AtlasDebugScene <id>`), each over the
/// scene it's drawn in:
///
/// - `an-funnel-day`: the Overview's daily chart; `an-funnel-day-new` on a
///   day still arriving, `an-funnel-day-push` on a day something was pushed.
/// - `an-chg-day`: After Changes, a day after new keywords.
/// - `an-bd-day`: Break It Down's inspector, Germany's 90-day line.
/// - `an-sub-ret-week`: the save rate by week.
/// - `an-stab-day`: crashes per 1,000 sessions.
/// - `pr-prod-hist-range`: Prices by Country's histogram.
///
/// "Downloads per day" has its own: `an-paths-day`, `an-paths-day-new`.
enum ChartBalloonDebugScenes {
    struct Scene: Hashable {
        /// The scene under it.
        var base: String
        var opens: ChartBalloonDebugLaunch
    }

    static let scenes: [String: Scene] = [
        "an-funnel-day": scene("an-funnel", "analytics.funnel.chart.plot", back: 12),
        "an-funnel-day-new": scene("an-funnel", "analytics.funnel.chart.plot", back: 1),
        "an-funnel-day-push": scene("an-funnel", "analytics.funnel.chart.plot", back: 6),
        "an-chg-day": scene("an-chg", "analytics.changes.chart.plot", back: 8),
        "an-bd-day": scene("an-bd-de", "analytics.breakdown.inspector.trend", back: 30),
        "an-sub-ret-week": scene("an-sub-ret", "analytics.retention.chart", back: 2),
        "an-stab-day": scene("an-stab", "analytics.stability.chart", back: 4),
        "pr-prod-hist-range": scene("pr-prod-hist", "countries.histogram", back: 2),
    ]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard let scene = scenes[id] else { return nil }
        ChartBalloonDebugLaunch.pending = scene.opens
        return AnalyticsDebugScenes.view(for: scene.base) ?? PricesByCountryPageDebugScenes.view(for: scene.base)
    }

    private static func scene(_ base: String, _ chart: String, back: Int) -> Scene {
        Scene(base: base, opens: ChartBalloonDebugLaunch(chart: chart, back: back))
    }
}
#endif
