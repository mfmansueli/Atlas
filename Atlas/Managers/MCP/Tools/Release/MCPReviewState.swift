//
//  MCPReviewState.swift
//  Atlas
//

import Foundation

/// What App Review has and what's ready for it, as the Submit sheet lists
/// it, for the release tools.
@MainActor
struct MCPReviewState {
    var items: [ReviewItem] = []
    var submissions: [VersionSubmission] = []
    var names: [ReviewItemPart: String] = [:]
    /// What couldn't be read; the rest stands.
    var problems: [String] = []

    static func load(for status: ReleaseStatus, app: StoreApp, in context: MCPToolContext, now: Date) async -> MCPReviewState {
        let services = context.workspace.services
        var state = MCPReviewState()
        var events: [InAppEvent] = []
        do {
            events = try await services.inAppEvents.events(for: app)
        } catch {
            state.problems.append(String(localized: "In-App Events weren’t read: \(error.localizedDescription)", comment: "kind:other · MCP, get_release"))
        }
        for event in events { state.names[ReviewItemPart(kind: .event, resourceID: event.id)] = ReleaseViewModel.displayName(of: event) }
        do {
            let review = try await services.release.review(for: app, platform: status.version.platform)
            let offered = ReleaseViewModel.offeredEvents(in: events, now: now)
            let problems = offered.reduce(into: [InAppEvent.ID: ReviewItem.Problem]()) { $0[$1.id] = problem(of: $1, now: now) }
            let queued = PromotedQueuedChanges(context.workspace.changes.changes(for: app.id))
            state.items = ReviewItemBuilder(
                snapshot: review, events: offered, eventProblems: problems, queuedPictures: Set(queued.pictures.keys)
            ).items()
            state.submissions = review.submissions
            state.names.merge(review.names) { _, own in own }
            if !review.unread.isEmpty {
                state.problems.append(String(
                    localized: "Some of what’s ready couldn’t be read, so readyItems may miss something.", comment: "kind:other · MCP, get_release"
                ))
            }
        } catch {
            state.submissions = status.submission.map { [$0] } ?? []
            state.problems.append(String(localized: "What’s ready wasn’t read: \(error.localizedDescription)", comment: "kind:other · MCP, get_release"))
        }
        return state
    }

    private static func problem(of event: InAppEvent, now: Date) -> ReviewItem.Problem? {
        let missing = event.missing(now: now)
        guard !missing.isEmpty else { return nil }
        return ReviewItem.Problem(text: missing.formatted(.list(type: .and)), destination: .section(.inAppEvents, .showInAppEvents(eventID: event.id)))
    }

    /// An item by its id, or by the App Store Connect id of what it's
    /// about.
    func item(_ id: String) -> ReviewItem? {
        items.first { $0.id == id } ?? items.first { $0.ownerID == id }
    }

    /// The items that can go with the version now.
    var ready: [ReviewItem] { items.filter { $0.problem == nil } }

    // MARK: - JSON

    var itemsJSON: JSONValue {
        .array(items.map { item in
            var object: [String: JSONValue] = [
                "id": .string(item.id), "kind": .string(item.kind.rawValue), "name": .string(item.name), "whatChanges": .string(item.changeTitle),
                "facts": .string(item.facts), "canGoNow": .bool(item.problem == nil), "needsVersion": .bool(item.needsVersion),
            ]
            if let reason = item.needsVersionReason { object["whyNeedsVersion"] = .string(reason) }
            if let problem = item.problem { object["missing"] = .string(problem.text) }
            if let caution = item.caution { object["note"] = .string(caution) }
            return .object(object)
        })
    }

    var submissionsJSON: JSONValue { .array(submissions.map(json)) }

    /// `{id, state, submittedDate, items}`: each item with its own state.
    func json(_ submission: VersionSubmission) -> JSONValue {
        [
            "id": .string(submission.id),
            "state": .string(submission.state),
            "hasVersion": .bool(submission.versionID != nil),
            "submittedDate": submission.submitted.map { .string($0.formatted(.iso8601)) } ?? .null,
            "items": .array(submission.activeItems.map { item in
                [
                    "kind": .string(item.part.kind.rawValue), "id": .string(item.part.resourceID),
                    "name": (names[item.part] ?? item.name).map(JSONValue.string) ?? .null,
                    "state": item.state.map { .string($0.rawValue) } ?? .null,
                ]
            }),
        ]
    }
}
