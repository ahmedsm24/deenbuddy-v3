// DeenBuddy/Features/Journal/PrivateEntriesView.swift
import DeenBuddyKit
import SwiftUI

struct PrivateEntriesView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    let kind: PrivateEntryKind
    @State private var record = PrivateEntries()
    @State private var draft: Draft?
    @State private var ready = false
    @State private var pendingRemoval: PrivateEntry?
    @State private var loadError: String?

    private var title: String {
        switch kind {
        case .journal: "Private Journal"
        case .moment: "Saved Moments"
        case .silver: "Silver’s Memories"
        }
    }

    var body: some View {
        List {
            if let loadError {
                Section {
                    Text(loadError)
                    Button("Retry", action: load)
                }
            }
            Section {
                let entries = record.entries(of: kind)
                if entries.isEmpty && ready {
                    Text(kind == .journal ? "Your reflections will appear here." : "Save a memory, milestone, or small moment.")
                        .foregroundStyle(DBColor.textSecondary)
                }
                ForEach(entries) { entry in
                    Button {
                        draft = Draft(entry: entry)
                    } label: {
                        VStack(alignment: .leading, spacing: DBSpacing.xs) {
                            Text(entry.title.isEmpty ? "Untitled" : entry.title).font(.headline)
                            if !entry.body.isEmpty {
                                Text(entry.body).lineLimit(2)
                            }
                            Text(entry.modifiedAt, format: .dateTime.month().day().year())
                                .font(.footnote)
                        }
                        .foregroundStyle(DBColor.textPrimary)
                    }
                    .swipeActions {
                        Button("Delete", role: .destructive) { pendingRemoval = entry }
                    }
                }
            } footer: {
                Text("Entries stay out of Together. Your device backups may include them.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(DBColor.ivory.ignoresSafeArea())
        .overlay {
            if scenePhase != .active { DBColor.ivory.ignoresSafeArea() }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button {
                draft = Draft(entry: nil)
            } label: {
                Label("New entry", systemImage: "plus")
            }
            .disabled(!ready)
            .accessibilityIdentifier("privateEntries.new")
        }
        .onAppear(perform: load)
        .sheet(item: $draft) { draft in
            PrivateEntryEditor(draft: draft, kind: kind, save: save)
        }
        .confirmationDialog("Delete this entry?", isPresented: Binding(
            get: { pendingRemoval != nil },
            set: { if !$0 { pendingRemoval = nil } }
        ), presenting: pendingRemoval) { entry in
            Button("Delete entry", role: .destructive) {
                do {
                    try commit { $0.remove(entry.id) }
                } catch {
                    loadError = "The entry couldn’t be deleted. It is still in your list."
                }
            }
        }
    }

    private func load() {
        do {
            record = try model.personalStore.load(PrivateEntries.self) ?? PrivateEntries()
            ready = true
            loadError = nil
        } catch {
            ready = false
            loadError = "Your entries couldn’t be opened. The original data is kept."
        }
    }

    private func save(_ entry: PrivateEntry) throws {
        try commit { $0.save(entry) }
    }

    private func commit(_ edit: (inout PrivateEntries) -> Void) throws {
        // Reload so editing one collection preserves changes made in the other.
        var next = try model.personalStore.load(PrivateEntries.self) ?? PrivateEntries()
        edit(&next)
        try model.personalStore.save(next)
        record = next
        loadError = nil
    }
}

private struct Draft: Identifiable {
    let id = UUID()
    let entry: PrivateEntry?
}

private struct PrivateEntryEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    let draft: Draft
    let kind: PrivateEntryKind
    let save: (PrivateEntry) throws -> Void
    @State private var title: String
    @State private var text: String
    @State private var error: String?
    @State private var confirmDiscard = false

    init(draft: Draft, kind: PrivateEntryKind, save: @escaping (PrivateEntry) throws -> Void) {
        self.draft = draft
        self.kind = kind
        self.save = save
        _title = State(initialValue: draft.entry?.title ?? "")
        _text = State(initialValue: draft.entry?.body ?? "")
    }

    private var isEdited: Bool { title != (draft.entry?.title ?? "") || text != (draft.entry?.body ?? "") }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                TextEditor(text: $text)
                    .frame(minHeight: 200)
                    .accessibilityLabel("Private entry")
                    .accessibilityIdentifier("privateEntries.editor")
                if let error { Text(error).foregroundStyle(DBColor.textAccent) }
            }
            .navigationTitle(draft.entry == nil ? "New entry" : "Edit entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if isEdited { confirmDiscard = true } else { dismiss() }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: commit).disabled(!isEdited)
                }
            }
            .confirmationDialog("Discard your edits?", isPresented: $confirmDiscard) {
                Button("Discard", role: .destructive) { dismiss() }
            }
        }
        .overlay {
            if scenePhase != .active { DBColor.ivory.ignoresSafeArea() }
        }
        .interactiveDismissDisabled(isEdited)
    }

    private func commit() {
        do {
            let now = Date()
            if var entry = draft.entry {
                try entry.revise(title: title, body: text, now: now)
                try save(entry)
            } else {
                try save(PrivateEntry(kind: kind, title: title, body: text, now: now))
            }
            dismiss()
        } catch PrivateEntry.ValidationError.empty {
            error = "Enter a title or a reflection."
        } catch PrivateEntry.ValidationError.tooLong {
            error = "Use at most 120 characters in the title and 20,000 in the entry."
        } catch {
            self.error = "The entry couldn’t be saved. Your edits are still here."
        }
    }
}
