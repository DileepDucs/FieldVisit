//
//  Visit.swift
//  FieldVisit
//
//  Created by Dileep Jaiswal on 18/12/26.
//

import Foundation
import SwiftData

/// The outcome recorded for a shop visit.
enum VisitOutcome: String, CaseIterable, Codable {
    case successful = "Successful"
    case followUp = "Follow-up required"
    case closed = "Shop closed"
}

/// Tracks the lifecycle of a visit during synchronization.
enum SyncStatus: String, Codable {
    case pending, syncing, synced, failed
}

/// A locally persisted shop visit and its synchronization metadata.
@Model
final class Visit {
    /// A stable identifier used for storage and idempotent uploads.
    @Attribute(.unique) var id: UUID
    var shopName: String
    var outcome: VisitOutcome
    var note: String
    var createdAt: Date
    var syncStatus: SyncStatus
    var retryCount: Int
    /// The earliest time a failed visit can be retried automatically.
    var nextRetryAt: Date?

    /// Creates a new visit in the pending state.
    init(shopName: String, outcome: VisitOutcome, note: String, createdAt: Date = .now) {
        id = UUID()
        self.shopName = shopName
        self.outcome = outcome
        self.note = note
        self.createdAt = createdAt
        syncStatus = .pending
        retryCount = 0
    }

    /// Converts the stored visit into a value suitable for API requests.
    var payload: VisitPayload {
        VisitPayload(id: id, shopName: shopName, outcome: outcome,
                     note: note, createdAt: createdAt)
    }
}

/// The data sent to the server, independent of SwiftData.
struct VisitPayload: Codable, Sendable {
    let id: UUID
    let shopName: String
    let outcome: VisitOutcome
    let note: String
    let createdAt: Date
}
