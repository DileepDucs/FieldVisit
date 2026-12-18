//
//  FieldVisitApp.swift
//  FieldVisit
//
//  Created by Dileep Jaiswal on 18/12/26.
//

import SwiftUI
import SwiftData

/// App entry point. Creates the persistent store and shared sync dependencies.
@main
@MainActor
struct FieldVisitApp: App {
    private let container: ModelContainer
    private let repository: VisitRepository
    private let api = MockVisitAPI()
    @State private var syncEngine: SyncEngine

    /// Initializes the SwiftData container and sync engine.
    init() {
        do {
            let container = try ModelContainer(for: Visit.self)
            self.container = container
            let repository = VisitRepository(container: container)
            self.repository = repository
            let engine = SyncEngine(repository: repository, api: api)
            _syncEngine = State(initialValue: engine)
        } catch {
            fatalError("Unable to open the local visit store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            VisitsView(repository: repository, syncEngine: syncEngine, api: api)
                .modelContainer(container)
        }
    }
}
