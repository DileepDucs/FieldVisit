//
//  VisitsView.swift
//  FieldVisit
//
//  Created by Dileep Jaiswal on 18/12/26.
//

import SwiftUI
import SwiftData

/// Displays today’s visits, sync status and offline simulation controls.
struct VisitsView: View {
    @Query(sort: \Visit.createdAt, order: .reverse) private var visits: [Visit]
    @Environment(\.scenePhase) private var scenePhase
    @State private var showingForm = false
    @State private var simulateOffline = false
    @State private var recoveryError = false

    let repository: VisitRepository
    let syncEngine: SyncEngine
    let api: MockVisitAPI

    /// Filters persisted visits to the current calendar day.
    private var todaysVisits: [Visit] {
        visits.filter { Calendar.current.isDateInToday($0.createdAt) }
    }

    /// Counts today’s successfully synchronized visits.
    private var syncedCount: Int {
        todaysVisits.count { $0.syncStatus == .synced }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 12) {
                        metric("Visits today", count: todaysVisits.count, icon: "building.2")
                        metric("Synced", count: syncedCount, icon: "checkmark.icloud")
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Toggle("Simulate offline", isOn: $simulateOffline)
                            .font(.subheadline.weight(.medium))
                        Label(simulateOffline ? "Visits are saved on this device" : "Ready to sync",
                              systemImage: simulateOffline ? "wifi.slash" : "wifi")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .background(.background, in: RoundedRectangle(cornerRadius: 16))

                    if recoveryError || syncEngine.errorMessage != nil {
                        Text("Unable to save sync progress. Try again.")
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }

                    HStack {
                        Text("Your visits").font(.headline)
                        Spacer()
                        Button("Retry sync") {
                            Task { await syncEngine.sync(force: true) }
                        }.font(.subheadline.weight(.semibold))
                    }

                    if todaysVisits.isEmpty {
                        ContentUnavailableView("No visits yet", systemImage: "storefront",
                                               description: Text("Log your first shop visit. Your work is saved even without signal."))
                    } else {
                        ForEach(todaysVisits) { visit in
                            VisitRow(visit: visit)
                        }
                    }
                }
                .padding(20)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Today's visits")
            .safeAreaInset(edge: .bottom) {
                Button {
                    showingForm = true
                } label: {
                    Label("Log visit", systemImage: "plus")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .padding()
                .background(.bar)
            }
            .sheet(isPresented: $showingForm) {
                VisitForm(repository: repository) {
                    Task { await syncEngine.sync() }
                }
            }
            .onChange(of: simulateOffline) { _, offline in
                Task {
                    await api.setOnline(!offline)
                    if !offline { await syncEngine.sync(force: true) }
                }
            }
            // Recover interrupted uploads and periodically retry outstanding visits.
            .task {
                do {
                    try syncEngine.recoverInterruptedVisits()
                } catch {
                    recoveryError = true
                }
                while !Task.isCancelled {
                    await syncEngine.sync()
                    do {
                        try await Task.sleep(for: .seconds(5))
                    } catch { break }
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    Task { await syncEngine.sync() }
                }
            }
        }
        .tint(Color(red: 0.12, green: 0.42, blue: 0.33))
    }

    /// Displays a summary count for the dashboard.
    private func metric(_ title: String, count: Int, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.tint)
            Text(count.formatted()).font(.largeTitle.bold())
            Text(title).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
    }
}

/// Presents a saved visit with its current synchronization status.
private struct VisitRow: View {
    let visit: Visit

    private var status: (label: String, icon: String, color: Color) {
        switch visit.syncStatus {
        case .pending: ("Pending", "clock", .orange)
        case .syncing: ("Syncing", "arrow.triangle.2.circlepath", .blue)
        case .synced: ("Synced", "checkmark.circle.fill", .green)
        case .failed: ("Retrying", "exclamationmark.circle", .orange)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text(visit.shopName).font(.headline)
                Spacer()
                Label(status.label, systemImage: status.icon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(status.color)
            }
            Text("\(visit.outcome.rawValue) · \(visit.createdAt.formatted(date: .omitted, time: .shortened))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !visit.note.isEmpty {
                Text(visit.note).font(.subheadline)
            }
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 14))
    }
}
