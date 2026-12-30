//
//  GetAgeRatingTool.swift
//  Atlas
//

import Foundation

/// `get_age_rating`: the age rating questionnaire of an app's version being
/// prepared, with App Store Connect's answers and the queued ones on top,
/// and the rating they add up to.
struct GetAgeRatingTool: MCPTool {
    let definition = MCPToolDefinition(
        name: "get_age_rating",
        title: "Read the age rating questionnaire",
        description: """
        Returns the age rating questionnaire of an app: each question's id, text, group and the answers it takes \
        (none, infrequent or frequent; or no and yes), the current answer (App Store Connect's, with changes \
        waiting in Atlas on top), and the rating they add up to: calculated from the answers, override when the \
        app is rated higher than calculated ("Rate higher than calculated", with overrides listing the ratings \
        allowed). regions has the countries with ratings of their own (australia, brazil, korea, vietnam) and \
        everywhereElse, each with fromAnswers (worked out from Apple's published tables for the answers above) and \
        apple (Apple's own value for the answers App Store Connect has now, null when it couldn't be read): when nothing \
        waits in Atlas, apple is the one on the App Store. Propose answers, or an override with its reason, with propose_age_rating.
        """,
        inputSchema: MCPToolDefinition.schema(
            ["appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps.")],
            required: ["appId"]
        ),
        proposalKind: nil
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let app = try await context.workspace.app(matching: arguments.string("appId"))
        let content = try await context.workspace.services.appInformation.content(for: app, versionID: nil)
        let builder = AppInformationChangeBuilder(appID: app.id, ids: content.ids, versionString: content.version?.versionString)
        let values = builder.ageRating(content.ageRating, with: context.workspace.changes.changes(for: app.id, section: .appInformation))
        let result: JSONValue = [
            "app": ["appId": .string(app.id), "name": .string(app.name)],
            "version": content.version.map { .string($0.versionString) } ?? .null,
            "rating": .string(values.preview.effective.title),
            "calculated": .string(values.preview.calculated.title),
            "override": values.override.map { .string($0.title) } ?? .null,
            "overrides": .array(values.overrideChoices.map { .string($0.title) }),
            "regions": .object(Self.regions(values)),
            "questions": .array(AgeRatingQuestion.allCases.map { $0.mcpJSON(current: values) }),
        ]
        return .read(result, target: String(localized: "\(app.name) · Age Rating"))
    }

    private static func regions(_ values: AgeRatingValues) -> [String: JSONValue] {
        let apple = values.territories
        func entry(_ fromAnswers: String, _ apple: String?) -> JSONValue {
            ["fromAnswers": .string(fromAnswers), "apple": apple.map { .string($0) } ?? .null]
        }
        var regions = AgeRatingRegion.allCases.reduce(into: [String: JSONValue]()) { result, region in
            result[region.rawValue] = entry(values.preview.title(in: region), apple?.title(in: region))
        }
        regions["everywhereElse"] = entry(values.preview.effective.title, apple?.everywhereElse.map(AgeRatingTerritoryValues.title))
        return regions
    }
}
