//
//  VisitRepository.swift
//  FieldVisit
//
//  Created by Dileep Jaiswal on 18/12/26.
//

import Foundation
import SwiftData

/// Manages visit storage through a single main-actor SwiftData context.
@MainActor
final class VisitRepository {
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init(container: ModelContainer) {
        self.container = container
    }

    /// Saves a new visit locally before it is eligible for upload.
    func add(shopName: String, outcome: VisitOutcome, note: String) throws {
        let visit = Visit(shopName: shopName, outcome: outcome, note: note)
        context.insert(visit)
        try save()
    }

    /// Returns visits that still need synchronization, oldest first.
    func unsyncedVisits() throws -> [Visit] {
        try context.fetch(FetchDescriptor<Visit>(
            sortBy: [SortDescriptor(\.createdAt)]
        )).filter { $0.syncStatus != .synced }
    }

    /// Commits changes and rolls back the context if saving fails.
    func save() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
