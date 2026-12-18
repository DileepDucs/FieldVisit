//
//  SyncEngineTests.swift
//  FieldVisit
//
//  Created by Dileep Jaiswal on 18/12/26.
//

import Foundation
import SwiftData
import Testing
@testable import FieldVisit

/// Verifies upload failures, retries and interrupted upload recovery.
@MainActor
struct SyncEngineTests {
    /// Creates an isolated in-memory store for each test.
    private func makeRepository() throws -> VisitRepository {
        let container = try ModelContainer(for: Visit.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return VisitRepository(container: container)
    }

    /// Checks that failed uploads keep their data and can succeed on retry.
    @Test func failedUploadIsRetainedAndCanRetry() async throws {
        let repository = try makeRepository()
        let api = MockVisitAPI()
        let engine = SyncEngine(repository: repository, api: api)
        try repository.add(shopName: "City Mart", outcome: .successful, note: "Order")
        await api.setOnline(false)
        await engine.sync()
        let visit = try #require(repository.unsyncedVisits().first)
        #expect(visit.syncStatus == .failed)
        #expect(visit.retryCount == 1)
        #expect(visit.nextRetryAt != nil)

        await api.setOnline(true)
        await engine.sync(force: true)
        #expect(visit.syncStatus == .synced)
        #expect(try repository.unsyncedVisits().isEmpty)
    }

    /// Checks that an interrupted upload is requeued and synchronized.
    @Test func interruptionIsRecovered() async throws {
        let repository = try makeRepository()
        let engine = SyncEngine(repository: repository, api: MockVisitAPI())
        try repository.add(shopName: "Shop", outcome: .closed, note: "")
        let visit = try #require(repository.unsyncedVisits().first)
        visit.syncStatus = .syncing
        try repository.save()
        try engine.recoverInterruptedVisits()
        #expect(visit.syncStatus == .pending)
        await engine.sync()
        #expect(visit.syncStatus == .synced)
    }
}
