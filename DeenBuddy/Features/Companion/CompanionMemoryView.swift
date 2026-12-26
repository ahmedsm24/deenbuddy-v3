// DeenBuddy/Features/Companion/CompanionMemoryView.swift
import Combine
import DeenBuddyKit
import SwiftUI
import UIKit

@MainActor
struct CompanionMemoryView: View {
    let suggestion: String
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var memory = CompanionMemory()
    @State private var ready = false
    @State private var editingID: UUID?
    @State private var category: CompanionMemory.Category = .other
    @State private var draft = ""
    @State private var clear = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                if let errorMessage { Text(errorMessage).foregroundStyle(DBColor.textPrimary) }
                if ready {
                    Section {
                        Toggle("Use saved memories", isOn: Binding(get: { memory.enabled }, set: { enabled in
                            save { $0.enabled = enabled }
                        }))
                    } footer: {
                        Text("Only information you choose to save is kept as memory. It stays on this iPhone.")
                    }
                    Section("Saved memories") {
                        if memory.entries.isEmpty { Text("Nothing saved yet.").foregroundStyle(DBColor.textSecondary) }
                        ForEach(memory.entries) { item in
                            Button {
                                editingID = item.id
                                category = item.category
                                draft = item.text
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(item.category.title).font(.headline)
                                    Text(item.text)
                                    if item.category == .wellbeing { Text(item.date, style: .date).font(.caption) }
                                }
                                .foregroundStyle(DBColor.textPrimary)
                            }
                            .swipeActions {
                                Button("Delete", role: .destructive) { save { $0.remove(item.id) } }
                            }
                        }
                    }
                    Section(editingID == nil ? "Add a memory" : "Edit memory") {
                        Picker("Category", selection: $category) {
                            ForEach(CompanionMemory.Category.allCases) { Text($0.title).tag($0) }
                        }
                        TextField("What may the companion remember?", text: $draft, axis: .vertical)
                            .lineLimit(2...4)
                            .onChange(of: draft) { _, value in if value.count > 140 { draft = String(value.prefix(140)) } }
                        Button(editingID == nil ? "Remember" : "Save changes", action: approve)
                            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        if let editingID {
                            Button("Delete this memory", role: .destructive) {
                                if save({ $0.remove(editingID) }) { resetDraft() }
                            }
                        }
                        if !draft.isEmpty { Button("Not now", action: resetDraft) }
                    }
                    if !memory.entries.isEmpty || memory.enabled {
                        Section { Button("Clear all memories", role: .destructive) { clear = true } }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(DBColor.ivory.ignoresSafeArea())
            .navigationTitle("Memory")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .confirmationDialog("Clear all memories?", isPresented: $clear, titleVisibility: .visible) {
                Button("Clear all memories", role: .destructive, action: erase)
            }
            .onAppear {
                load()
                if ready { draft = String(suggestion.prefix(140)) }
            }
            .onChange(of: phase) { _, phase in
                if phase == .active { load() }
                else { hide() }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.protectedDataWillBecomeUnavailableNotification)) { _ in hide() }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.protectedDataDidBecomeAvailableNotification)) { _ in load() }
        }
    }

    private func load() {
        guard phase == .active, UIApplication.shared.isProtectedDataAvailable else { return }
        do {
            memory = try app.personalStore.load(CompanionMemory.self) ?? CompanionMemory()
            ready = true
            errorMessage = nil
        } catch { errorMessage = "Saved memories are unavailable. Unlock your iPhone and try again." }
    }

    private func hide() {
        ready = false
        memory = CompanionMemory()
        resetDraft()
    }

    private func resetDraft() {
        draft = ""
        editingID = nil
        category = .other
    }

    private func approve() {
        let old = memory.entries.first { $0.id == editingID }
        let date = old?.category == category ? old?.date ?? Date() : Date()
        guard let entry = CompanionMemory.Entry(id: editingID ?? UUID(), category: category, text: draft, date: date) else { return }
        var updated = memory
        guard updated.approve(entry) else { errorMessage = "You can keep up to 30 memories."; return }
        if save({ $0 = updated }) { resetDraft() }
    }

    @discardableResult
    private func save(_ edit: (inout CompanionMemory) -> Void) -> Bool {
        guard ready, phase == .active, UIApplication.shared.isProtectedDataAvailable else { return false }
        var next = memory
        edit(&next)
        do {
            if next.entries.isEmpty && !next.enabled { try app.personalStore.delete(CompanionMemory.self) }
            else { try app.personalStore.save(next) }
            memory = next
            errorMessage = nil
            return true
        } catch { errorMessage = "Memory couldn’t be saved."; return false }
    }

    private func erase() {
        if save({ $0 = CompanionMemory() }) { resetDraft() }
    }
}
