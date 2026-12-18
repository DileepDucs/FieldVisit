//
//  VisitForm.swift
//  FieldVisit
//
//  Created by Dileep Jaiswal on 18/12/26.
//

import SwiftUI

/// Collects visit details and saves them to local storage.
struct VisitForm: View {
    @Environment(\.dismiss) private var dismiss
    @State private var shopName = ""
    @State private var outcome = VisitOutcome.successful
    @State private var note = ""
    @State private var showingError = false

    let repository: VisitRepository
    let onSaved: () -> Void

    /// Removes surrounding whitespace before validating the shop name.
    private var cleanedName: String {
        shopName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Shop name") {
                    TextField("e.g. Patel Grocery", text: $shopName)
                        .textContentType(.organizationName)
                }
                Section("Outcome") {
                    Picker("Visit outcome", selection: $outcome) {
                        ForEach(VisitOutcome.allCases, id: \.self) { outcome in
                            Text(outcome.rawValue).tag(outcome)
                        }
                    }
                    .pickerStyle(.inline)
                }
                Section("Note") {
                    TextField("Add visit notes", text: $note, axis: .vertical)
                        .lineLimit(3...6)
                }
                Section {
                    Label("Saved on this device, even when offline.", systemImage: "checkmark.shield")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Log visit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do {
                            // Save locally before starting synchronization.
                            try repository.add(shopName: cleanedName, outcome: outcome,
                                               note: note.trimmingCharacters(in: .whitespacesAndNewlines))
                            onSaved()
                            dismiss()
                        } catch {
                            showingError = true
                        }
                    }
                    .disabled(cleanedName.isEmpty)
                }
            }
            .alert("Could not save visit", isPresented: $showingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Your form is still available. Please try again.")
            }
        }
    }
}
