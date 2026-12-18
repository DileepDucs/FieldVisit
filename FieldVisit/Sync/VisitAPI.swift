//
//  VisitAPI.swift
//  FieldVisit
//
//  Created by Dileep Jaiswal on 18/12/26.
//

import Foundation

/// Defines the service contract for uploading visits.
protocol VisitAPI: Sendable {
    /// Uploads a visit using its stable identifier.
    func upload(_ visit: VisitPayload) async throws
}

/// An in-memory API stub that simulates successful and offline requests.
actor MockVisitAPI: VisitAPI {
    enum SyncError: Error {
        case offline
    }

    private var isOnline = true
    private var uploadedVisits: [UUID: VisitPayload] = [:]

    /// Controls simulated connectivity for the offline demo.
    func setOnline(_ online: Bool) {
        isOnline = online
    }

    func upload(_ visit: VisitPayload) async throws {
        try await Task.sleep(for: .milliseconds(300))
        guard isOnline else { throw SyncError.offline }
        // The stable visit ID models an idempotent server-side upsert.
        uploadedVisits[visit.id] = visit
    }
}
