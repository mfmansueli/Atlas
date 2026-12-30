//
//  StoreSearchLookup+Asking.swift
//  Atlas
//

import Foundation

extension StoreSearchLookup {
    /// Questions asked at once.
    static let width = 3

    /// Asks a few at a time and hands over each outcome as it comes. Once
    /// one has to wait, the rest wait too, without asking.
    @MainActor
    func ask(_ queries: [StoreSearchQuery], each: (StoreSearchQuery, StoreSearchOutcome) -> Void) async {
        await withTaskGroup(of: (StoreSearchQuery, StoreSearchOutcome).self) { group in
            var next = queries.makeIterator()
            var held: StoreSearchOutcome?
            for _ in 0..<Self.width {
                guard let query = next.next() else { break }
                group.addTask { await (query, outcome(for: query)) }
            }
            for await (query, outcome) in group {
                guard !Task.isCancelled else { break }
                each(query, outcome)
                if case .waits = outcome { held = outcome }
                if let held {
                    while let query = next.next() {
                        each(query, held)
                    }
                } else if let query = next.next() {
                    group.addTask { await (query, self.outcome(for: query)) }
                }
            }
        }
    }
}
