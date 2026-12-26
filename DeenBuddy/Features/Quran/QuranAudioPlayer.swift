// DeenBuddy/Features/Quran/QuranAudioPlayer.swift
import AVFoundation
import Combine
import DeenBuddyKit
import Foundation
import MediaPlayer

@MainActor
final class QuranAudioPlayer: ObservableObject {
    @Published private(set) var progress = QuranListening()
    @Published private(set) var playing = false
    @Published private(set) var loading = false
    @Published private(set) var issue: String?
    @Published private(set) var importedSurahs: Set<Int> = []
    @Published private(set) var importing = false
    private var storageSession = UUID()
    private let player = AVPlayer()
    private var store: DomainStore<PrivateDomain>?
    private var surahs: [QuranSurah] = []
    private var itemObservation: NSKeyValueObservation?
    private var endObserver: NSObjectProtocol?
    private var timer: Any?
    private var remote: [(MPRemoteCommand, Any)] = []
    private var resumeAfterInterruption = false
    private var subscriptions = Set<AnyCancellable>()
    private var sessionID = UUID()

    func attach(_ store: DomainStore<PrivateDomain>, surahs: [QuranSurah]) {
        self.surahs = surahs
        guard self.store == nil else { return }
        do {
            progress = try store.load(QuranListening.self) ?? QuranListening()
            self.store = store
            reloadImports()
            issue = nil
        } catch {
            issue = "Saved listening progress is unavailable."
        }
    }

    func play(_ verse: QuranVerseID, scope: QuranListening.Scope) {
        guard progress.reciter != .imported || importedSurahs.contains(verse.surah) else {
            issue = "Import an MP3 for this surah first."
            return
        }
        detachItem()
        progress.move(to: verse, scope: scope)
        persist()
        open()
    }

    func resume() {
        guard progress.verse != nil else { return }
        if player.currentItem?.status == .readyToPlay && !loading {
            start()
        } else {
            open()
        }
    }

    func pause() {
        resumeAfterInterruption = false
        pausePlayback()
    }

    func select(_ reciter: QuranReciter) {
        select(reciter, continuePlaying: true)
    }

    private func select(_ reciter: QuranReciter, continuePlaying: Bool) {
        guard progress.reciter != reciter else { return }
        let wasPlaying = playing || loading
        pause()
        detachItem()
        progress.select(reciter)
        persist()
        if wasPlaying && continuePlaying { open() }
    }

    func speed(_ rate: Double) {
        guard QuranListening.speeds.contains(rate) else { return }
        progress.speed = rate
        if playing { player.rate = Float(rate) }
        persist()
        nowPlaying()
    }

    func step(_ direction: Int, surahOnly: Bool = false, auto: Bool = false) {
        guard let current = progress.verse,
              let index = surahs.firstIndex(where: { $0.id == current.surah }) else { return }
        let chapter = surahs[index]
        if progress.reciter != .imported, !surahOnly, (1...chapter.verseCount).contains(current.verse + direction) {
            play(.init(surah: chapter.id, verse: current.verse + direction), scope: progress.scope)
            return
        }
        // An entire surah ends at its last verified verse. Manual controls can jump chapters.
        guard !auto else { finish(); return }
        let candidates = direction > 0 ? Array(surahs.dropFirst(index + 1)) : Array(surahs.prefix(index).reversed())
        guard let target = candidates.first(where: { progress.reciter != .imported || importedSurahs.contains($0.id) }) else { return }
        let verse = progress.reciter != .imported && direction < 0 && !surahOnly ? target.verseCount : 1
        play(.init(surah: target.id, verse: verse), scope: progress.scope)
    }

    func persist() {
        guard let store else { return }
        do { try store.save(progress) }
        catch { issue = "Listening progress could not be saved." }
    }

    func teardown() {
        // The root also tears down after an erase. Never recreate a deleted record.
        store = nil
        storageSession = UUID()
        importedSurahs = []
        importing = false
        pause()
        detachItem()
        if let timer { player.removeTimeObserver(timer); self.timer = nil }
        for (command, token) in remote { command.removeTarget(token) }
        remote.removeAll()
        subscriptions.removeAll()
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func importMP3(_ source: URL, surah: Int) async {
        guard !importing else { return }
        guard let store, surahs.contains(where: { $0.id == surah }) else {
            issue = "Quran storage isn’t ready. Reopen Quran and try importing again."
            return
        }
        guard !importedSurahs.contains(surah) else {
            issue = "Remove the existing recording for this surah before importing another."
            return
        }
        let session = storageSession
        importing = true
        issue = nil
        defer { if session == storageSession { importing = false } }

        do {
            let staged = try await Task.detached(priority: .utility) { try Self.stageMP3(source) }.value
            defer { try? FileManager.default.removeItem(at: staged.deletingLastPathComponent()) }
            let asset = AVURLAsset(url: staged)
            let duration = (try await asset.load(.duration)).seconds
            let tracks = try await asset.loadTracks(withMediaType: .audio)
            guard duration.isFinite, duration > 0, !tracks.isEmpty,
                  session == storageSession, !Task.isCancelled else { throw ImportError.invalidAudio }

            try store.installQuranAudio(staged, for: surah)
            importedSurahs.insert(surah)
            select(.imported, continuePlaying: false)
            if !importedSurahs.contains(progress.verse?.surah ?? 0) {
                progress.move(to: .init(surah: surah, verse: 1), scope: .surah)
                persist()
            }
        } catch {
            guard session == storageSession else { return }
            if let failure = error as? ImportError {
                issue = failure.errorDescription
            } else {
                issue = "Couldn’t read or save this recording. Move it to On My iPhone in Files and check available storage."
            }
        }
    }

    func removeImport(for surah: Int) {
        guard let store, let url = QuranImport.fileURL(for: surah, in: store.directory) else { return }
        do {
            let isCurrent = progress.reciter == .imported && progress.verse?.surah == surah
            if isCurrent {
                pause()
                detachItem()
            }
            try FileManager.default.removeItem(at: url)
            importedSurahs.remove(surah)
            if isCurrent {
                progress.verse = nil
                progress.seconds = 0
                persist()
                MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            }
        } catch {
            issue = "Couldn’t remove the recording."
        }
    }

    func showImportError() {
        issue = "Couldn’t open the selected file. Try choosing an MP3 saved on this iPhone."
    }

    private enum ImportError: LocalizedError {
        case invalidAudio, unreadableFile, invalidSize

        var errorDescription: String? {
            switch self {
            case .invalidAudio: "The selected file couldn’t be decoded as audio."
            case .unreadableFile: "Choose an MP3 file saved in Files."
            case .invalidSize: "The MP3 must be nonempty and no larger than 100 MB."
            }
        }
    }

    private nonisolated static func stageMP3(_ source: URL) throws -> URL {
        let hasAccess = source.startAccessingSecurityScopedResource()
        defer { if hasAccess { source.stopAccessingSecurityScopedResource() } }
        guard source.pathExtension.lowercased() == "mp3" else { throw ImportError.unreadableFile }
        let coordinator = NSFileCoordinator()
        var coordinationError: NSError?
        var result: Result<URL, Error>?
        coordinator.coordinate(readingItemAt: source, options: [], error: &coordinationError) { readable in
            result = Result { try copyMP3(readable) }
        }
        if let result { return try result.get() }
        if let coordinationError { throw coordinationError }
        throw ImportError.unreadableFile
    }

    private nonisolated static func copyMP3(_ source: URL) throws -> URL {
        let properties = try source.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard properties.isRegularFile == true, properties.isSymbolicLink != true else {
            throw ImportError.unreadableFile
        }
        guard let size = properties.fileSize, (1...QuranImport.maximumFileBytes).contains(size) else {
            throw ImportError.invalidSize
        }
        let files = FileManager.default
        let folder = files.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let staged = folder.appendingPathComponent("recording.mp3")
        try files.createDirectory(at: folder, withIntermediateDirectories: false)
        do {
            try files.copyItem(at: source, to: staged)
            let copied = try staged.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard (1...QuranImport.maximumFileBytes).contains(copied) else { throw ImportError.invalidSize }
            return staged
        } catch {
            try? files.removeItem(at: folder)
            throw error
        }
    }

    private func reloadImports() {
        guard let store else { return }
        importedSurahs = Set(surahs.compactMap { surah in
            guard let url = QuranImport.fileURL(for: surah.id, in: store.directory),
                  FileManager.default.fileExists(atPath: url.path) else { return nil }
            return surah.id
        })
    }

    private func open() {
        guard let verse = progress.verse, let surah = surahs.first(where: { $0.id == verse.surah }) else { return }
        let recording = progress.reciter == .imported
            ? store.flatMap { QuranImport.fileURL(for: surah.id, in: $0.directory) }
            : progress.reciter.recording(for: verse, in: surah)
        guard let url = recording,
              !url.isFileURL || importedSurahs.contains(surah.id) else {
            issue = "This recording is unavailable."
            return
        }
        configureControls()
        detachItem()
        issue = nil
        loading = true
        playing = false
        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)
        itemObservation = item.observe(\.status, options: [.initial, .new]) { [weak self, weak item] _, _ in
            Task { @MainActor in
                guard let self, let item, self.player.currentItem === item else { return }
                switch item.status {
                case .readyToPlay:
                    guard self.loading else { return }
                    let id = self.sessionID
                    let duration = item.duration.seconds
                    let saved = self.progress.seconds
                    let offset = saved.isFinite && saved > 0 && duration.isFinite && saved < duration ? saved : 0
                    if offset > 0 {
                        await self.player.seek(to: CMTime(seconds: offset, preferredTimescale: 600))
                    }
                    guard self.sessionID == id, self.loading else { return }
                    self.loading = false
                    self.start()
                case .failed:
                    self.fail()
                default: break
                }
            }
        }
        endObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { [weak self, weak item] _ in
            Task { @MainActor in
                guard let self, let item, self.player.currentItem === item else { return }
                if self.progress.reciter != .imported && self.progress.scope == .surah { self.step(1, auto: true) }
                else { self.finish() }
            }
        }
        let id = sessionID
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(20))
            guard let self, self.sessionID == id, self.loading else { return }
            self.fail()
        }
    }

    private func fail() {
        detachItem()
        loading = false
        playing = false
        issue = progress.reciter == .imported
            ? "The saved recording couldn’t play. Try importing it again."
            : "The stream couldn’t play. Check your connection and try again."
        nowPlaying()
    }

    private func finish() {
        pausePlayback()
        detachItem()
        progress.seconds = 0
        persist()
        nowPlaying()
    }

    private func detachItem() {
        sessionID = UUID()
        itemObservation = nil
        if let endObserver { NotificationCenter.default.removeObserver(endObserver); self.endObserver = nil }
        player.replaceCurrentItem(with: nil)
    }

    private func start() {
        do {
            let audio = AVAudioSession.sharedInstance()
            try audio.setCategory(.playback, mode: .default)
            try audio.setActive(true)
            let rate = QuranListening.speeds.contains(progress.speed) ? progress.speed : 1
            player.playImmediately(atRate: Float(rate))
            playing = true
            issue = nil
            nowPlaying()
        } catch {
            issue = "Audio is unavailable right now. Try again after the interruption."
        }
    }

    private func pausePlayback() {
        player.pause()
        if loading { detachItem() }
        loading = false
        playing = false
        let elapsed = player.currentTime().seconds
        if player.currentItem != nil, elapsed.isFinite && elapsed >= 0 { progress.seconds = elapsed }
        persist()
        nowPlaying()
    }

    private func configureControls() {
        guard timer == nil else { return }
        timer = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 3, preferredTimescale: 600), queue: .main) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.playing else { return }
                let seconds = self.player.currentTime().seconds
                guard seconds.isFinite && seconds >= 0 else { return }
                self.progress.seconds = seconds
                self.persist()
                self.nowPlaying()
            }
        }
        NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification).sink { [weak self] note in
            let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            let options = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            Task { @MainActor in
                guard let self else { return }
                if type == AVAudioSession.InterruptionType.began.rawValue {
                    self.resumeAfterInterruption = self.playing
                    self.pausePlayback()
                } else if type == AVAudioSession.InterruptionType.ended.rawValue {
                    let shouldResume = self.resumeAfterInterruption && AVAudioSession.InterruptionOptions(rawValue: options).contains(.shouldResume)
                    self.resumeAfterInterruption = false
                    if shouldResume { self.resume() }
                }
            }
        }.store(in: &subscriptions)
        NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification).sink { [weak self] note in
            let reason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
            if reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
                Task { @MainActor in self?.pause() }
            }
        }.store(in: &subscriptions)
        let commands = MPRemoteCommandCenter.shared()
        remote = [
            (commands.playCommand, commands.playCommand.addTarget { [weak self] _ in Task { @MainActor in self?.resume() }; return .success }),
            (commands.pauseCommand, commands.pauseCommand.addTarget { [weak self] _ in Task { @MainActor in self?.pause() }; return .success }),
            (commands.nextTrackCommand, commands.nextTrackCommand.addTarget { [weak self] _ in Task { @MainActor in self?.step(1) }; return .success }),
            (commands.previousTrackCommand, commands.previousTrackCommand.addTarget { [weak self] _ in Task { @MainActor in self?.step(-1) }; return .success }),
        ]
    }

    private func nowPlaying() {
        guard let verse = progress.verse, let surah = surahs.first(where: { $0.id == verse.surah }) else { return }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: progress.reciter == .imported ? surah.title : "\(surah.title) · Ayah \(verse.verse)",
            MPMediaItemPropertyArtist: progress.reciter.title,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: progress.seconds,
            MPNowPlayingInfoPropertyPlaybackRate: playing ? progress.speed : 0,
        ]
    }
}
