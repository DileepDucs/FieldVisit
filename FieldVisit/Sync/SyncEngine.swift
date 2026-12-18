//
//  SyncEngine.swift
//  FieldVisit
//
//  Created by Dileep Jaiswal on 18/12/26.
//

import Foundation
import Observation

/// Coordinates visit uploads, retries and recovery after interruptions.
@MainActor
@Observable
final class SyncEngine {
    private let repository: VisitRepository
    private let api: any VisitAPI
    private let now: () -> Date
    private var isRunning = false
    private var needsAnotherPass = false
    private(set) var errorMessage: String?

    init(repository: VisitRepository, api: any VisitAPI, now: @escaping () -> Date = { .now }) {
        self.repository = repository
        self.api = api
        self.now = now
    }

    /// Requeues visits whose uploads were interrupted by app termination.
    func recoverInterruptedVisits() throws {
        for visit in try repository.unsyncedVisits() where visit.syncStatus == .syncing {
            visit.syncStatus = .pending
            visit.nextRetryAt = nil
        }
        try repository.save()
    }

    /// Processes outstanding visits. A forced request bypasses retry delays.
    func sync(force: Bool = false) async {
        // Coalesce concurrent sync requests into a later pass.
        guard !isRunning else {
            needsAnotherPass = true
            return
        }

        isRunning = true
        defer { isRunning = false }
        var ignoreBackoff = force

        repeat {
            needsAnotherPass = false
            do {
                errorMessage = nil
                for visit in try repository.unsyncedVisits() {
                    if !ignoreBackoff, let retryAt = visit.nextRetryAt, retryAt > now() {
                        continue
                    }
                    try await upload(visit)
                }
            } catch {
                errorMessage = "Could not save sync progress. Please retry."
            }
            ignoreBackoff = false
        } while needsAnotherPass && !Task.isCancelled
    }

    /// Persists sync progress and schedules a retry when an upload fails.
    private func upload(_ visit: Visit) async throws {
        visit.syncStatus = .syncing
        try repository.save()

        do {
            try await api.upload(visit.payload)
        } catch is CancellationError {
            visit.syncStatus = .pending
            try repository.save()
            throw CancellationError()
        } catch {
            visit.syncStatus = .failed
            visit.retryCount += 1
            // Use exponential backoff with a maximum delay of 60 seconds.
            let delay = min(60.0, pow(2.0, Double(min(visit.retryCount, 6))))
            visit.nextRetryAt = now().addingTimeInterval(delay)
            try repository.save()
            return
        }

        visit.syncStatus = .synced
        visit.nextRetryAt = nil
        try repository.save()
    }
}
