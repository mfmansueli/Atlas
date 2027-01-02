//
//  AppStoreConnectClient+ReviewSummaries.swift
//  Atlas
//

import Foundation

extension AppStoreConnectClient {
    /// Apple's summaries of the app's reviews, each with its storefront
    /// (`GET /v1/apps/{id}/customerReviewSummarizations`). Apple wants the
    /// platforms named; without a storefront it answers every one, so one
    /// request is enough for all of them.
    func customerReviewSummarizations(appID: String) async throws -> [AppInformationResourceDocument<CustomerReviewSummarizationAttributes>.Resource] {
        var next: URL? = url("/v1/apps/\(appID)/customerReviewSummarizations", query: [
            URLQueryItem(name: "filter[platform]", value: "IOS,MAC_OS,TV_OS,VISION_OS"),
            URLQueryItem(name: "fields[customerReviewSummarizations]", value: "createdDate,locale,platform,text,territory"),
            URLQueryItem(name: "include", value: "territory"),
            URLQueryItem(name: "limit", value: "200"),
        ])
        var resources: [AppInformationResourceDocument<CustomerReviewSummarizationAttributes>.Resource] = []
        while let pageURL = next {
            let page: AppStoreConnectLinkedPage<CustomerReviewSummarizationAttributes> = try await get(pageURL)
            resources += page.data
            next = page.links?.next
        }
        return resources
    }
}
