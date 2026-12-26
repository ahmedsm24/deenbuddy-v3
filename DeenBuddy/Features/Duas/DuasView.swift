// DeenBuddy/Features/Duas/DuasView.swift
import DeenBuddyKit
import SwiftUI

struct DuasView: View {
    @Environment(AppModel.self) private var model
    @State private var corpus: QuranCorpus?
    @State private var loadFailed = false
    @State private var favorites = DuaFavorites()
    @State private var favoritesOnly = false
    @State private var issue: String?
    @State private var canSave = false

    var body: some View {
        Group {
            if let corpus {
                List {
                    if let issue {
                        Text(issue)
                        Button("Retry favorites", action: loadFavorites)
                    }
                    Toggle("Favorites only", isOn: $favoritesOnly)
                    if favoritesOnly && favorites.ids.isEmpty { Text("Your saved duas will appear here.") }
                    ForEach(DuaCategory.allCases) { category in
                        let entries = QuranicDua.entries.filter {
                            $0.category == category && (!favoritesOnly || favorites.ids.contains($0.id))
                        }
                        if !entries.isEmpty {
                            Section(category.rawValue) {
                                ForEach(entries) { dua in
                                    NavigationLink {
                                        detail(dua, corpus: corpus)
                                    } label: {
                                        VStack(alignment: .leading) {
                                            Text(dua.title)
                                            Text(dua.reference).font(.caption).foregroundStyle(DBColor.textSecondary)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Section("Content") {
                        Text("This collection shows the full Quran verses around each supplication. References are shown with each entry.")
                        if let url = URL(string: "https://tanzil.net/") {
                            Link("Arabic text · Tanzil Project", destination: url)
                        }
                        Text("English interpretation · Marmaduke Pickthall")
                    }
                }
                .scrollContentBackground(.hidden)
            } else if loadFailed {
                ContentUnavailableView("Duas unavailable", systemImage: "book.closed",
                                       description: Text("The bundled source could not be opened."))
            } else {
                ProgressView("Opening Duas")
            }
        }
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle("Duas")
        .accessibilityIdentifier("duas.library")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            loadFavorites()
            if corpus == nil {
                do {
                    corpus = try await Task.detached { try QuranCorpus.bundled() }.value
                } catch { loadFailed = true }
            }
        }
    }

    private func detail(_ dua: QuranicDua, corpus: QuranCorpus) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DBSpacing.lg) {
                SectionHeader(title: dua.title, subtitle: dua.reference)
                Button(favorites.ids.contains(dua.id) ? "Remove favorite" : "Save favorite") { toggle(dua.id) }
                    .buttonStyle(.dbSecondary)
                    .disabled(!canSave)
                if let issue { Text(issue).foregroundStyle(DBColor.textAccent) }
                ForEach(dua.verses(in: corpus)) { verse in
                    VStack(alignment: .leading, spacing: DBSpacing.md) {
                        Text("\(verse.id.surah):\(verse.id.verse)").font(.footnote.monospacedDigit())
                        Text(verse.arabic)
                            .font(DBFont.arabic())
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        Text(verse.translation).font(DBFont.body())
                    }
                    .textSelection(.enabled)
                    .dbCard()
                }
            }
            .padding(DBSpacing.lg)
        }
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle("Supplication")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func loadFavorites() {
        do {
            favorites = try model.personalStore.load(DuaFavorites.self) ?? DuaFavorites()
            issue = nil
            canSave = true
        } catch {
            canSave = false
            issue = "Saved favorites are unavailable. The original data is kept."
        }
    }

    private func toggle(_ id: String) {
        guard canSave else { return }
        var next = favorites
        next.toggle(id)
        do {
            try model.personalStore.save(next)
            favorites = next
            issue = nil
        } catch {
            issue = "Your favorite couldn’t be saved. Try again when storage is available."
        }
    }
}
