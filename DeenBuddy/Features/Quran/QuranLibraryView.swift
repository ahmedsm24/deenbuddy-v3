// DeenBuddy/Features/Quran/QuranLibraryView.swift
import DeenBuddyKit
import SwiftUI
import UniformTypeIdentifiers

struct QuranLibraryView: View {
    @Environment(AppModel.self) private var model
    @EnvironmentObject private var audio: QuranAudioPlayer
    @State private var corpus: QuranCorpus?
    @State private var reading = QuranReading()
    @State private var query = ""
    @State private var mode: LibraryMode = .read

    private enum LibraryMode: String, CaseIterable, Identifiable {
        case read = "Read", listen = "Listen", bookmarks = "Bookmarks"
        var id: Self { self }
    }
    @State private var failedCorpus = false
    @State private var storageMessage: String?
    @State private var canSaveReading = false

    var body: some View {
        Group {
            if let corpus {
                library(corpus)
            } else if failedCorpus {
                ContentUnavailableView {
                    Label("Quran text unavailable", systemImage: "book.closed")
                } description: {
                    Text("The bundled Quran files could not be opened or verified.")
                } actions: {
                    Button("Try again") { Task { await loadCorpus() } }
                }
            } else {
                ProgressView("Opening Quran")
            }
        }
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle("Quran")
        .task {
            loadReading()
            if corpus == nil { await loadCorpus() }
            if let corpus { audio.attach(model.personalStore, surahs: corpus.surahs) }
        }
    }

    private func library(_ corpus: QuranCorpus) -> some View {
        List {
            if let storageMessage {
                Section {
                    Text(storageMessage)
                    Button("Retry saved reading progress", action: loadReading)
                }
            }
            Section {
                if let last = reading.lastRead,
                   let surah = corpus.surahs.first(where: { $0.id == last.surah }),
                   (1...surah.verseCount).contains(last.verse) {
                    NavigationLink("Continue Reading · \(surah.title), Ayah \(last.verse)") {
                        reader(surah, corpus: corpus, startAt: last)
                    }
                    .accessibilityIdentifier("quran.continue.reading")
                }
                if let last = audio.progress.verse,
                   let surah = corpus.surahs.first(where: { $0.id == last.surah }) {
                    Button("Continue Listening · \(surah.title)") { mode = .listen; audio.resume() }
                        .accessibilityIdentifier("quran.continue.listening")
                }
            }
            Section {
                Picker("Quran mode", selection: $mode) {
                    ForEach(LibraryMode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            if mode == .listen {
                Section("Recitation") { QuranAudioControls(surahs: corpus.surahs) }
            }

            if mode == .bookmarks {
                Section("Bookmarks") {
                    if reading.bookmarks.isEmpty { Text("You haven’t saved any verses yet.") }
                    ForEach(sortedBookmarks, id: \.self) { id in
                        if let surah = corpus.surahs.first(where: { $0.id == id.surah }),
                           (1...surah.verseCount).contains(id.verse) {
                            NavigationLink("\(surah.title) · Verse \(id.verse)") {
                                reader(surah, corpus: corpus, startAt: id)
                            }
                        }
                    }
                }
            } else {
                Section("Surahs") {
                    ForEach(corpus.surahs.filter { surah in
                        matchesQuery(surah) && (mode != .listen || audio.progress.reciter != .imported
                                               || audio.importedSurahs.contains(surah.id))
                    }) { surah in
                        if mode == .listen {
                            Button {
                                audio.play(.init(surah: surah.id, verse: 1), scope: .surah)
                            } label: {
                                surahLabel(surah)
                            }
                            .accessibilityIdentifier("quran.listen.\(surah.id)")
                        } else {
                            NavigationLink {
                                reader(surah, corpus: corpus, startAt: nil)
                            } label: {
                                surahLabel(surah)
                            }
                            .accessibilityIdentifier("quran.surah.\(surah.id)")
                        }
                    }
                }
            }
            Section("Sources") {
                if let tanzilURL = URL(string: "https://tanzil.net/") {
                    Link("Arabic text and chapter data · Tanzil Project", destination: tanzilURL)
                }
                Text("English interpretation · Mohammed Marmaduke William Pickthall")
                    .foregroundStyle(DBColor.textSecondary)
            }
        }
        .scrollContentBackground(.hidden)
        .searchable(text: $query, prompt: "Find a surah")
    }

    private func surahLabel(_ surah: QuranSurah) -> some View {
        HStack {
            Text(surah.id.formatted()).foregroundStyle(DBColor.textAccent)
            VStack(alignment: .leading) {
                Text(surah.title).font(.headline)
                Text("\(surah.meaning) · \(surah.verseCount) verses")
                    .font(.footnote).foregroundStyle(DBColor.textSecondary)
            }
            Spacer()
            Text(surah.arabic).font(DBFont.arabic(.title3))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var sortedBookmarks: [QuranVerseID] {
        reading.bookmarks.sorted { ($0.surah, $0.verse) < ($1.surah, $1.verse) }
    }

    private func matchesQuery(_ surah: QuranSurah) -> Bool {
        query.isEmpty || String(surah.id) == query || surah.title.localizedCaseInsensitiveContains(query)
            || surah.arabic.contains(query) || surah.meaning.localizedCaseInsensitiveContains(query)
    }

    private func reader(_ surah: QuranSurah, corpus: QuranCorpus, startAt: QuranVerseID?) -> some View {
        QuranReaderView(
            surah: surah,
            verses: corpus.verses(in: surah),
            startAt: startAt,
            reading: $reading,
            canSave: canSaveReading,
            onBookmark: { id in saveReading { $0.toggleBookmark(id) } },
            onMarkRead: { id in saveReading { $0.markRead(id) } }
        )
    }

    private func loadCorpus() async {
        failedCorpus = false
        do {
            corpus = try await Task.detached(priority: .userInitiated) { try QuranCorpus.bundled() }.value
            if let corpus { audio.attach(model.personalStore, surahs: corpus.surahs) }
        } catch {
            failedCorpus = true
        }
    }

    private func loadReading() {
        do {
            reading = try model.personalStore.load(QuranReading.self) ?? QuranReading()
            canSaveReading = true
            storageMessage = nil
        } catch {
            canSaveReading = false
            storageMessage = "Saved Quran progress is unavailable. The original data is kept."
        }
    }

    private func saveReading(_ edit: (inout QuranReading) -> Void) -> Bool {
        guard canSaveReading else { return false }
        var next = reading
        edit(&next)
        do {
            try model.personalStore.save(next)
            reading = next
            return true
        } catch {
            return false
        }
    }
}

private struct QuranReaderView: View {
    let surah: QuranSurah
    let verses: [QuranVerse]
    let startAt: QuranVerseID?
    @Binding var reading: QuranReading
    let canSave: Bool
    let onBookmark: (QuranVerseID) -> Bool
    let onMarkRead: (QuranVerseID) -> Bool

    @State private var showSaveError = false
    @State private var savedPosition: QuranVerseID?
    @State private var position: QuranVerseID?
    @State private var initialized = false
    @EnvironmentObject private var audio: QuranAudioPlayer

    var body: some View {
        ScrollView {
            LazyVStack(spacing: DBSpacing.lg) {
                ForEach(verses) { verse in
                    verseCard(verse).id(verse.id)
                }
            }
            .scrollTargetLayout()
            .padding(DBSpacing.lg)
        }
        .scrollPosition(id: $position, anchor: .top)
        .onAppear {
            guard !initialized else { return }
            initialized = true
            position = startAt ?? verses.first?.id
        }
        .onChange(of: position) { _, value in
            if let value, value != reading.lastRead, canSave { _ = onMarkRead(value) }
        }
        .safeAreaInset(edge: .bottom) {
            if let issue = audio.issue {
                Text(issue).font(.footnote)
                    .padding(DBSpacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(DBColor.card)
            } else if let playingVerse = audio.progress.verse, audio.playing || audio.loading {
                HStack {
                    Text(audio.progress.reciter == .imported ? "Listening offline · Surah \(playingVerse.surah)"
                         : "Listening · \(playingVerse.surah):\(playingVerse.verse)").font(.footnote)
                    Spacer()
                    Button("Pause", systemImage: "pause.fill", action: audio.pause)
                }
                .padding(DBSpacing.md)
                .background(DBColor.card)
            }
        }
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle(surah.title)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Quran progress couldn’t be saved", isPresented: $showSaveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your previously saved progress is kept. Try again when storage is available.")
        }
    }

    private func verseCard(_ verse: QuranVerse) -> some View {
        VStack(alignment: .leading, spacing: DBSpacing.md) {
            HStack {
                Text("\(surah.id):\(verse.id.verse)")
                    .font(.footnote.monospacedDigit())
                    .accessibilityLabel("Surah \(surah.id), verse \(verse.id.verse)")
                Spacer()
                if audio.progress.reciter != .imported {
                    Button {
                        audio.play(verse.id, scope: .verse)
                    } label: {
                        Image(systemName: "play.circle").frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Listen to ayah \(verse.id.verse)")
                }
                Button {
                    showSaveError = !onBookmark(verse.id)
                } label: {
                    Image(systemName: reading.bookmarks.contains(verse.id) ? "bookmark.fill" : "bookmark")
                        .frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel(reading.bookmarks.contains(verse.id) ? "Remove bookmark" : "Bookmark verse")
                .disabled(!canSave)
                .accessibilityIdentifier("quran.bookmark.\(surah.id).\(verse.id.verse)")
            }
            Text(verse.arabic)
                .font(DBFont.arabic())
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .textSelection(.enabled)
            Text(verse.translation)
                .font(DBFont.body())
                .textSelection(.enabled)
            Button(savedPosition == verse.id ? "Reading position saved" : "Save reading position") {
                if onMarkRead(verse.id) {
                    savedPosition = verse.id
                } else {
                    showSaveError = true
                }
            }
            .buttonStyle(.dbSecondary)
            .disabled(!canSave)
        }
        .foregroundStyle(DBColor.textPrimary)
        .dbCard()
    }
}


private struct QuranAudioControls: View {
    @EnvironmentObject private var audio: QuranAudioPlayer
    let surahs: [QuranSurah]
    @State private var importSurah = 1
    @State private var pickingFile = false
    @State private var confirmingRemoval = false

    var body: some View {
        VStack(alignment: .leading, spacing: DBSpacing.sm) {
            Text(audio.progress.reciter == .imported ? "Imported recitations · Offline"
                 : "Streaming · Internet required")
                .font(.footnote).foregroundStyle(DBColor.textSecondary)
            Picker("Reciter", selection: Binding(get: { audio.progress.reciter }, set: audio.select)) {
                ForEach(QuranReciter.allCases) { Text($0.title).tag($0) }
            }
            Picker("Speed", selection: Binding(get: { audio.progress.speed }, set: audio.speed)) {
                ForEach(QuranListening.speeds, id: \.self) { Text($0.formatted() + "×").tag($0) }
            }
            if let id = audio.progress.verse {
                let title = surahs.first { $0.id == id.surah }?.title ?? "Quran"
                Text(audio.progress.reciter == .imported ? title : "\(title) · Ayah \(id.verse)")
                    .font(.headline)
                HStack {
                    if audio.progress.reciter != .imported {
                        Button("Previous ayah", systemImage: "backward.end") { audio.step(-1) }
                    }
                    if audio.playing || audio.loading {
                        Button("Pause", systemImage: "pause.fill", action: audio.pause)
                    } else {
                        Button("Play", systemImage: "play.fill", action: audio.resume)
                    }
                    if audio.progress.reciter != .imported {
                        Button("Next ayah", systemImage: "forward.end") { audio.step(1) }
                    }
                }
                .buttonStyle(.borderless)
                .labelStyle(.iconOnly)
                HStack {
                    Button("Previous surah") { audio.step(-1, surahOnly: true) }
                    Spacer()
                    Button("Next surah") { audio.step(1, surahOnly: true) }
                }
                .buttonStyle(.borderless)
            }
            if audio.loading { ProgressView("Opening recitation…") }
            if let issue = audio.issue { Text(issue).font(.footnote) }
            if audio.progress.reciter != .imported {
                Text("Recordings streamed from EveryAyah.").font(.caption)
            }
            Divider()
            Picker("Surah to import", selection: $importSurah) {
                ForEach(surahs) { surah in Text("\(surah.id). \(surah.title)").tag(surah.id) }
            }
            .disabled(audio.importing)
            if audio.importedSurahs.contains(importSurah) {
                Button("Remove saved MP3", role: .destructive) { confirmingRemoval = true }
                    .disabled(audio.importing)
            } else {
                Button("Import MP3 from Files", systemImage: "square.and.arrow.down") { pickingFile = true }
                    .disabled(audio.importing)
            }
            if audio.importing { ProgressView("Importing recitation…") }
            Text("Choose a whole-surah MP3 that matches the selected surah. Saved recordings play offline.")
                .font(.caption).foregroundStyle(DBColor.textSecondary)
            Link(destination: URL(string: "https://surahquran.com/quran-mp3-qari-en-15.html")!) {
                Label("Find Sherif Mostafa MP3s", systemImage: "arrow.up.right")
            }
            .font(.subheadline)
            Text("Download a recording to Files, then import it here.").font(.caption)
                .foregroundStyle(DBColor.textSecondary)
        }
        .fileImporter(isPresented: $pickingFile, allowedContentTypes: [.mp3]) { result in
            let surah = importSurah
            switch result {
            case .success(let url): Task { await audio.importMP3(url, surah: surah) }
            case .failure: audio.showImportError()
            }
        }
        .confirmationDialog("Remove the saved recitation?", isPresented: $confirmingRemoval) {
            Button("Remove MP3", role: .destructive) { audio.removeImport(for: importSurah) }
        }
    }
}
