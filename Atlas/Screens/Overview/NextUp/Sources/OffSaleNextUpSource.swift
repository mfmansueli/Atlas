//
//  OffSaleNextUpSource.swift
//  Atlas
//

import Foundation

/// The countries where an app on the App Store isn't on sale for want of
/// something the person can give Apple. What Apple doesn't sell there at
/// all is only in App Compliance.
struct OffSaleNextUpSource: NextUpSource {
    var notices: [OffSaleNotice]
    /// Another line already asks for the age rating answers.
    var hidesMissingRating = false

    func entries(in context: NextUpContext) -> [NextUpEntry] {
        notices.filter { $0.reason.isYours && !(hidesMissingRating && $0.reason == .missingRating) }.map { notice in
            let why = notice.why(appName: context.appName)
            return NextUpEntry(
                impact: .revenue,
                date: .distantPast,
                row: OverviewRowContent(
                    id: "offSale.\(notice.reason.rawValue)", tone: .warn, lead: .symbol("globe"), title: notice.nextUpTitle, line: why,
                    action: .destination(SubmissionBlocker.appCompliance(toAnswer: 0, toEnter: 0).destination)
                ),
                menuDetail: why
            )
        }
    }
}
