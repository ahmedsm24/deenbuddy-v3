// DeenBuddy/Features/Companion/CompanionView.swift
import Combine
import DeenBuddyKit
import SwiftUI
import UIKit
import OSLog

@MainActor
struct CompanionView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var conversation = CompanionConversation()
    @State private var knowledge: CompanionKnowledge?
    @State private var draft = ""
    @State private var currentQuestion = ""
    @State private var partial = ""
    @State private var showMemory = false
    @State private var memoryDraft = ""
    private enum ReplyError: Error { case rejectedOutput }
    private let logger = Logger(subsystem: "DeenBuddy", category: "OfflineCompanion")
    @State private var issue: String?
    @State private var fallbackSources: [QuranVerseID] = []
    @State private var task: Task<Void, Never>?
    @State private var requestID: UUID?
    @State private var ready = false
    @State private var deleteConfirmation = false
    @FocusState private var editing: Bool

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: DBSpacing.md) {
                    Label("Private · On this iPhone", systemImage: "lock.shield")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(DBColor.textSecondary)
                        .frame(maxWidth: .infinity)
                        .accessibilityIdentifier("companion.offline")
                    if let issue {
                        Text(issue).foregroundStyle(DBColor.textPrimary)
                        if !ready { Button("Try again", action: restore) }
                        if let knowledge, !fallbackSources.isEmpty {
                            sourceCards(knowledge.citations(fallbackSources))
                        }
                    }
                    if ready {
                        if conversation.turns.isEmpty && task == nil {
                            welcome
                        }
                        ForEach(conversation.turns) { turn in
                            answerCard(question: turn.question, answer: turn.answer, references: turn.references)
                        }
                        if task != nil {
                            answerCard(question: currentQuestion, answer: partial, references: [])
                            if partial.isEmpty { ProgressView("Thinking…").font(.footnote) }
                        }
                    }
                    Color.clear.frame(height: 1).id("companion.latest")
                }
                .padding(DBSpacing.lg)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: partial) { _, _ in reader.scrollTo("companion.latest", anchor: .bottom) }
            .onChange(of: editing) { _, focused in
                if focused { reader.scrollTo("companion.latest", anchor: .bottom) }
            }
            .onChange(of: currentQuestion) { _, value in
                if !value.isEmpty { reader.scrollTo("companion.latest", anchor: .bottom) }
            }
            .onChange(of: conversation.turns.last?.id) { _, _ in
                reader.scrollTo("companion.latest", anchor: .bottom)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if ready { composer }
        }
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle("AI Companion")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Memory", systemImage: "person.text.rectangle") { cancel(); showMemory = true }
                    Button("Delete conversation", systemImage: "trash", role: .destructive) { deleteConfirmation = true }
                } label: {
                    Label("Conversation options", systemImage: "ellipsis.circle")
                }
                .disabled(scenePhase != .active || !UIApplication.shared.isProtectedDataAvailable)
            }
        }
        .sheet(isPresented: $showMemory, onDismiss: { memoryDraft = "" }) { CompanionMemoryView(suggestion: memoryDraft) }
        .confirmationDialog("Delete this conversation?", isPresented: $deleteConfirmation, titleVisibility: .visible) {
            Button("Delete conversation", role: .destructive, action: erase)
                .accessibilityIdentifier("companion.delete.confirm")
        }
        .onAppear(perform: restore)
        .onDisappear(perform: suspend)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { if !ready { restore() } }
            else { suspend() }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.protectedDataWillBecomeUnavailableNotification)) { _ in suspend() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.protectedDataDidBecomeAvailableNotification)) { _ in
            if scenePhase == .active && !ready { restore() }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)) { _ in
            cancel()
            LocalCompanionRuntime.shared.unload()
            if ready { issue = "The iPhone needed more memory. You can try again." }
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: DBSpacing.md) {
            Image(systemName: "sparkle").font(.title2).foregroundStyle(DBColor.textAccent)
                .accessibilityHidden(true)
            Text("What’s on your mind?").font(DBFont.display(.title2))
            Text("Talk something through, reflect on your day, or explore the Quran together.")
                .foregroundStyle(DBColor.textSecondary)
            ForEach(["What does the Quran say in 94:5?", "I need a little encouragement", "Help me reflect on sabr"], id: \.self) { prompt in
                Button { draft = prompt } label: {
                    Text(prompt).font(.subheadline)
                        .padding(.horizontal, DBSpacing.md).padding(.vertical, DBSpacing.sm)
                        .background(DBColor.lavender, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dbCard()
    }

    private var composer: some View {
        let canSend = task != nil || !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return HStack(alignment: .bottom, spacing: 9) {
            TextField("Message Deen Buddy", text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .textFieldStyle(.plain)
                .foregroundStyle(DBColor.textPrimary)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .frame(minHeight: 46)
                .background(DBColor.card, in: RoundedRectangle(cornerRadius: 23, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .strokeBorder(DBColor.hairline, lineWidth: 1)
                        .allowsHitTesting(false)
                }
                .focused($editing)
                .accessibilityIdentifier("companion.input")
                .onChange(of: draft) { _, value in
                    if value.count > 520 { draft = String(value.prefix(520)) }
                }
            Button {
                if task != nil { stopReply() } else { send() }
            } label: {
                Image(systemName: task == nil ? "arrow.up" : "stop.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(canSend ? DBColor.textOnAccent : DBColor.textSecondary)
                    .frame(width: 46, height: 46)
                    .background(canSend ? DBColor.plum : DBColor.lavender, in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
            .accessibilityLabel(task == nil ? "Send message" : "Stop response")
            .accessibilityIdentifier(task == nil ? "companion.send" : "companion.stop")
        }
        .padding(.horizontal, DBSpacing.lg)
        .padding(.vertical, DBSpacing.sm)
        .background(DBColor.ivory)
    }

    private func answerCard(question: String, answer: String, references: [QuranVerseID]) -> some View {
        VStack(alignment: .leading, spacing: DBSpacing.sm) {
            Text(question)
                .padding(DBSpacing.md)
                .background(DBColor.lavender, in: RoundedRectangle(cornerRadius: 18))
                .frame(maxWidth: .infinity, alignment: .trailing)
                .contextMenu {
                    Button("Remember this…", systemImage: "bookmark") {
                        cancel()
                        memoryDraft = question
                        showMemory = true
                    }
                }
            if !answer.isEmpty {
                Text(answer).textSelection(.enabled)
                    .padding(DBSpacing.md)
                    .background(DBColor.card, in: RoundedRectangle(cornerRadius: 18))
                    .accessibilityIdentifier("companion.answer")
            }
            let hasEvidenceIntent = CompanionIntent.classify(question, previous: conversation.turns.first).usesQuran
            let passages = hasEvidenceIntent ? knowledge?.citations(references) ?? [] : []
            if !passages.isEmpty { sourceCards(passages) }
        }
        .foregroundStyle(DBColor.textPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sourceCards(_ passages: [QuranVerse]) -> some View {
        DisclosureGroup("Retrieved Quran passages") {
            ForEach(passages) { verse in
                VStack(alignment: .leading, spacing: DBSpacing.sm) {
                    Text("Quran \(verse.id.surah):\(verse.id.verse)").font(.headline)
                    Text(verse.arabic)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .environment(\.layoutDirection, .rightToLeft)
                    Text(verse.translation)
                    Text("Pickthall English translation · Tanzil Arabic text").font(.caption)
                }
                .textSelection(.enabled)
                .padding(.vertical, DBSpacing.sm)
            }
        }
    }

    private func restore() {
        guard scenePhase == .active, UIApplication.shared.isProtectedDataAvailable else { return }
        do {
            conversation = try model.personalStore.load(CompanionConversation.self) ?? CompanionConversation()
            if !conversation.turns.allSatisfy({ $0.references.isEmpty }) {
                knowledge = try? CompanionKnowledge.bundled()
            }
            ready = true
            issue = nil
        } catch {
            issue = "Private chat storage is unavailable. Unlock your iPhone and try again."
        }
    }

    private func send() {
        guard ready, task == nil else { return }
        let question = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        draft = ""
        editing = false
        partial = ""
        currentQuestion = question
        issue = nil
        fallbackSources = []
        let previous = conversation.turns.last
        let intent = CompanionIntent.classify(question, previous: previous)
        let urgent = CompanionIntent.needsImmediateSupport(question)
        let petCare = CompanionIntent.petCareReply(for: question, previous: previous)
        let mode: CompanionMode = intent.usesQuran ? .knowledge : .reflection
        trace("Intent " + intent.rawValue)
        let request = UUID()
        let dataGeneration = model.dataGeneration
        requestID = request
        task = Task {
            defer {
                if requestID == request { cancel() }
            }
            var references: [QuranVerseID] = []
            var usedMemory = false
            do {
                var evidence: [QuranVerse] = []
                if !urgent && petCare == nil && intent.usesQuran && (CompanionAnswer.sourceLimitation(for: question) == nil || CompanionAnswer.asksForQuran(question)) {
                    let existing = knowledge
                    let lookup = Task.detached(priority: .userInitiated) {
                        let library = try existing ?? CompanionKnowledge.bundled()
                        try Task.checkCancellation()
                        return (library, try library.retrieve(question, previous: previous))
                    }
                    let (library, matches) = try await withTaskCancellationHandler {
                        try await lookup.value
                    } onCancel: {
                        lookup.cancel()
                    }
                    try Task.checkCancellation()
                    knowledge = library
                    evidence = Array(matches.prefix(3))
                    references = evidence.map(\.id)
                }

                let answer: String
                if urgent {
                    answer = "I’m glad you told me. If you might hurt yourself now or have already taken something, call your local emergency services now. If you can, move away from anything you might use to hurt yourself and ask someone you trust to stay with you. Are you in immediate danger right now?"
                } else if let petCare {
                    answer = petCare
                } else if let profile = CompanionIntent.profileReply(for: question, displayName: model.displayName) {
                    answer = profile
                } else if let direct = CompanionAnswer.directReply(for: question, evidence: evidence) {
                    answer = direct
                } else {
                    trace("Retrieval: " + String(evidence.count) + " verified records")
                    let memory = try? model.personalStore.load(CompanionMemory.self)
                    let context = memory?.context(for: question, intent: intent) ?? []
                    var response: String?
                    for attempt in 0..<2 {
                        let prompt = CompanionAnswer.prompt(question: question, mode: mode, previous: previous,
                            evidence: evidence, personalContext: context, retrying: attempt > 0)
                        trace("Prompt prepared · local inference starting")
                        do {
                            let reply = try await generate(prompt)
                            if reply.caseInsensitiveCompare(previous?.answer ?? "") != .orderedSame,
                               reply.caseInsensitiveCompare(question) != .orderedSame {
                                response = reply
                                break
                            }
                        } catch is ReplyError {
                            trace("Local model output rejected")
                        }
                        partial = ""
                    }
                    if let response {
                        usedMemory = !context.isEmpty
                        answer = response
                    } else {
                        answer = CompanionAnswer.usefulFallback(question: question, previous: previous, evidence: evidence)
                    }
                }
                let sourceNote = !evidence.isEmpty && CompanionAnswer.sourceLimitation(for: question) != nil
                    ? "\n\nI can share the Quran passages below. Hadith verification and religious rulings are outside my offline sources." : ""
                try Task.checkCancellation()
                guard requestID == request, model.dataGeneration == dataGeneration,
                      UIApplication.shared.isProtectedDataAvailable else { return }
                var updated = conversation
                updated.append(.init(mode: mode, question: question, answer: answer + sourceNote, references: references, usedMemory: usedMemory))
                try model.personalStore.save(updated)
                conversation = updated
                trace("Reply displayed")
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled, requestID == request else { return }
                draft = question
                fallbackSources = references
                if let failure = error as? LocalCompanionRuntime.Failure {
                    trace("Local inference failed: " + String(describing: failure))
                    issue = "The on-device model could not respond. Try again."
                } else if error is ReplyError {
                    trace("Local model could not produce an acceptable reply")
                    issue = "The on-device model couldn’t produce a reliable reply. You can retry or rephrase."
                } else {
                    trace("Local sources or storage unavailable")
                    issue = "The companion could not load its local sources or save the chat. Try again."
                }
            }
        }
    }

    private func generate(_ prompt: String) async throws -> String {
        var output = ""
        // Hold incomplete tokens back until a sentence can be checked.
        for try await token in LocalCompanionRuntime.shared.tokens(for: prompt) {
            try Task.checkCancellation()
            if output.isEmpty { trace("Local model generated tokens") }
            output += token
            let boundary = output.indices.reversed().first { index in
                guard ".!?".contains(output[index]) else { return false }
                let next = output.index(after: index)
                return next != output.endIndex && output[next].isWhitespace
            }
            if let boundary, let validated = CompanionAnswer.conversationReply(String(output[...boundary])) {
                partial = validated
            }
        }
        try Task.checkCancellation()
        guard let reply = CompanionAnswer.conversationReply(output) else { throw ReplyError.rejectedOutput }
        return reply
    }

    private func trace(_ stage: String) {
        #if DEBUG
        logger.debug("\(stage, privacy: .public)")
        #endif
    }

    private func stopReply() {
        draft = currentQuestion
        cancel()
    }

    private func cancel() {
        task?.cancel()
        task = nil
        requestID = nil
        currentQuestion = ""
        partial = ""
    }

    private func suspend() {
        cancel()
        ready = false
        memoryDraft = ""
        draft = ""
        issue = nil
        fallbackSources = []
        conversation = CompanionConversation()
        knowledge = nil
        LocalCompanionRuntime.shared.unload()
    }

    private func erase() {
        guard scenePhase == .active, UIApplication.shared.isProtectedDataAvailable else { return }
        cancel()
        do {
            try model.personalStore.delete(CompanionConversation.self)
            conversation = CompanionConversation()
            draft = ""
            fallbackSources = []
            issue = nil
            ready = true
        } catch {
            issue = "The conversation could not be deleted. Try again after unlocking your iPhone."
        }
    }
}
