// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Companion/CompanionKnowledge.swift
import CompanionIndex
import Foundation

public enum CompanionMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case knowledge, reflection

    public var id: Self { self }
    public var title: String { self == .knowledge ? "Islamic knowledge" : "Reflection" }
}

public struct CompanionConversation: PrivateRecord, Equatable {
    public static let recordKey = "companion.conversation"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.aiConversations]

    public struct Turn: Codable, Identifiable, Equatable, Sendable {
        public let id: UUID
        public let mode: CompanionMode
        public let question: String
        public let answer: String
        public let references: [QuranVerseID]
        public let usedMemory: Bool?

        public init(mode: CompanionMode, question: String, answer: String, references: [QuranVerseID], usedMemory: Bool = false) {
            id = UUID()
            self.mode = mode
            self.question = question
            self.answer = answer
            self.references = references
            self.usedMemory = usedMemory ? true : nil
        }
    }

    public private(set) var turns: [Turn] = []
    public init() {}

    public mutating func append(_ turn: Turn) {
        turns.append(turn)
        turns = Array(turns.suffix(50))
    }
}

public enum CompanionIntent: String, Sendable {
    case greeting, everyday, support, islamic, reference, followUp

    public static func needsImmediateSupport(_ question: String) -> Bool {
        let pattern = #"(?i)\b(?:i (?:want|plan|intend|am going|wanna|gonna) to (?:kill myself|end my life|hurt myself|die)|i (?:wanna|gonna|wan+na) kms|i am suicidal|i['’]m suicidal)\b"#
        return question.range(of: pattern, options: .regularExpression) != nil
    }

    /// Keeps a pet’s condition attributed to the animal and avoids model-generated care advice.
    public static func petCareReply(for question: String, previous: CompanionConversation.Turn? = nil) -> String? {
        let pet = #"(?i)\b(?:my|our|the) (?:cat|kitten|dog|puppy|pet)\b"#
        let illness = #"(?i)\b(?:sick|ill|unwell|hurt|injured|not well|isn['’]t well|not feeling well|won['’]t eat|not eating)\b"#
        let currentPet = question.range(of: pet, options: .regularExpression) != nil
        let currentIllness = question.range(of: pet + #"[^,.!?]{0,28}?"# + illness, options: .regularExpression) != nil && question.range(of: #"(?i)\b(?:but i|and i|i am|i'm)\b"#, options: .regularExpression) == nil
        let asksAboutFaith = question.range(of: #"(?i)\b(?:islam|islamic|allah|dua)\b"#, options: .regularExpression) != nil
        let priorPet = previous.map { $0.question.range(of: pet, options: .regularExpression) != nil
            && $0.question.range(of: illness, options: .regularExpression) != nil } ?? false
        let faithFollowUp = question.range(of: #"(?i)^\s*(?:what (?:does islam say|about islam)|islamic perspective|any dua)[?.!\s]*$"#,
                                            options: .regularExpression) != nil
        guard (currentPet && currentIllness) || (priorPet && faithFollowUp) else { return nil }

        var reply = "I’m sorry your pet isn’t well. If you’re worried about how they’re doing, contact a veterinarian."
        if asksAboutFaith {
            reply += " Islam encourages kindness to animals. The Prophet ﷺ taught that caring for a living being can bring reward (Sahih al-Bukhari 2363). You can make dua for your pet while getting them care."
        }
        return reply
    }

    public static func profileReply(for question: String, displayName: String) -> String? {
        let pattern = #"(?i)^\s*(?:what(?:['’]s| is) my name|do you know my name)[?.!\s]*$"#
        guard question.range(of: pattern, options: .regularExpression) != nil else { return nil }
        return displayName.isEmpty ? "You haven’t set a display name." : "Your display name is \(displayName)."
    }

    public static func classify(_ question: String, previous: CompanionConversation.Turn? = nil) -> Self {
        let input = question.lowercased()
        if input.matches(of: /\b[0-9]{1,3}\s*:\s*[0-9]{1,3}\b/).count > 0,
           input.range(of: #"^\s*(?:(?:explain|show|read|open)\s+)?[0-9]{1,3}\s*:\s*[0-9]{1,3}\s*[?.!]?\s*$|\b(quran|verse|ayah|surah)\b"#, options: .regularExpression) != nil {
            return .reference
        }
        let islamic = #"\b(quran|quranic|surah|ayahs?|ayats?|ayat|verses?|fatiha|faatiha|الفاتحة|islam|islamic|sabr|tawakkul|shukr|salah|salat|zakat|sawm|fasting|dhikr|dua|duas|tawbah|hadith|sunnah|tafsir|fatwa|fiqh|allah|wudu|ramadan|halal|haram)\b"#
        if let previous, previous.mode == .knowledge, previous.references.isEmpty,
           input.range(of: #"^\s*(?:anxiety|forgiveness|patience|hope|hardship|gratitude|rizq)[?.!\s]*$"#,
                       options: .regularExpression) != nil { return .islamic }
        let support = #"\b(feeling down|feel down|sad|anxious|anxiety|overwhelmed|upset|lonely|stressed|grieving|depressed|depression|hurt|cheer (me|myself) up|panic|rough day|hard day|hopeless)\b"#
        let asksForEvidence = #"\b(quran|quranic|verses?|ayahs?|ayats?|surah|dua|duas|hadith|tafsir|fatwa)\b|\bwhat does islam say\b"#
        if input.range(of: support, options: .regularExpression) != nil,
           input.range(of: asksForEvidence, options: .regularExpression) == nil { return .support }
        if input.range(of: islamic, options: .regularExpression) != nil { return .islamic }
        let follow = #"^\s*(why|how so|more|go on|tell me more|what about (that|it|this)|explain (that|it|this)|what (does|did) (it|that|this) mean|can you explain)\s*[?.!]*\s*$"#
        if previous != nil, input.range(of: follow, options: .regularExpression) != nil { return .followUp }
        let greeting = #"^\s*(hi|hey|hello|salaam|salam|assalamu alaikum|as-salamu alaykum|as salamu alaykum|how are you)([!.?\s]*)$"#
        if input.range(of: greeting, options: .regularExpression) != nil { return .greeting }
        return .everyday
    }

    public var usesQuran: Bool { self == .islamic || self == .reference || self == .followUp }
}

public struct CompanionKnowledge: Sendable {
    public enum IndexError: Error { case missingIndex, invalidIndex }

    private let index: URL
    private let corpus: QuranCorpus

    public static func bundled() throws -> Self {
        guard let index = Bundle.module.url(
            forResource: "quran-fts", withExtension: "sqlite3", subdirectory: "Companion"
        ) else { throw IndexError.missingIndex }
        return try Self(index: index, corpus: QuranCorpus.bundled())
    }

    public func citations(_ ids: [QuranVerseID]) -> [QuranVerse] {
        var seen: Set<QuranVerseID> = []
        return ids.compactMap { seen.insert($0).inserted ? corpus.verse($0) : nil }
    }

    public func retrieve(_ question: String, previous: CompanionConversation.Turn? = nil) throws -> [QuranVerse] {
        let intent = CompanionIntent.classify(question, previous: previous)
        guard intent.usesQuran else { return [] }
        let explicit = question.matches(of: /\b([0-9]{1,3})\s*:\s*([0-9]{1,3})\b/).compactMap { match -> QuranVerseID? in
            guard let surah = Int(match.1), let verse = Int(match.2) else { return nil }
            return QuranVerseID(surah: surah, verse: verse)
        }
        if !explicit.isEmpty { return citations(explicit) }

        if intent == .followUp {
            guard let previous, CompanionIntent.classify(previous.question, previous: previous).usesQuran else { return [] }
            return citations(previous.references)
        }
        let normalized = question.lowercased()
        let compact = normalized.filter(\.isLetter)
        if compact.contains("fatiha") || compact.contains("faatiha") || normalized.contains("الفاتحة"),
           let opening = corpus.surahs.first { return Array(corpus.verses(in: opening).prefix(3)) }
        if normalized.contains("surah") {
            let name = compact.replacingOccurrences(of: "surah", with: "")
            if let surah = corpus.surahs.sorted(by: { $0.title.count > $1.title.count }).first(where: {
                let title = $0.title.lowercased().filter(\.isLetter)
                return title.count >= 5 && name.contains(title)
            }) {
                return Array(corpus.verses(in: surah).prefix(3))
            }
        }
        let topics: [(String, [(Int, Int)])] = [
            (#"\b(sabr|patience|steadfast)\b"#, [(2, 153), (3, 200)]),
            (#"\b(shukr|gratitude|thankfulness)\b"#, [(14, 7)]),
            (#"\b(tawakkul|trust in allah|reliance on allah)\b"#, [(65, 3), (3, 159)]),
            (#"\b(hardship|ease|feeling down|rough day|hard day)\b"#, [(94, 5), (94, 6)]),
            (#"\b(anxiety|anxious|worry|overwhelmed|restlessness)\b"#, [(13, 28), (2, 153)]),
            (#"\b(hope|despair|forgiveness)\b"#, [(39, 53)]),
            (#"\b(rizq|provision)\b"#, [(28, 24), (65, 3)]),
            (#"\b(fasting|sawm|ramadan)\b"#, [(2, 183), (2, 185)]),
            (#"\b(dhikr|remembrance)\b"#, [(13, 28)]),
            (#"\b(dua|duas|supplication)\b.{0,40}\b(world|hereafter|goodness)\b"#, [(2, 201)]),
        ]
        if let topic = topics.first(where: { normalized.range(of: $0.0, options: .regularExpression) != nil }) {
            return citations(topic.1.map { QuranVerseID(surah: $0.0, verse: $0.1) })
        }
        let terms = Self.terms(normalized)
        guard (2...6).contains(terms.count) else { return [] }
        var hits = Array(repeating: DBVerseReference(surah: 0, verse: 0), count: 4)
        let queries = [terms]
        for candidate in queries {
            let query = candidate.map { "\"" + $0 + "\"" }.joined(separator: " AND ")
            let count = db_companion_lookup(index.path, query, &hits, Int32(hits.count))
            guard count >= 0 else { throw IndexError.invalidIndex }
            if count > 0 {
                return citations(hits.prefix(Int(count)).map {
                    QuranVerseID(surah: Int($0.surah), verse: Int($0.verse))
                })
            }
        }
        return []
    }

    private static func terms(_ input: String) -> [String] {
        let synonyms = [
            "sabr": "steadfast", "patience": "steadfast", "salah": "prayer", "salat": "prayer",
            "zakat": "poordue", "sawm": "fasting", "tawakkul": "trust", "shukr": "thankful",
            "dhikr": "remembrance", "tawbah": "repentance", "dua": "supplication", "duas": "supplication",
        ]
        let stop: Set<String> = [
            "about", "after", "also", "and", "are", "ask", "been", "but", "can", "could", "does", "doing",
            "explain", "for", "from", "give", "have", "help", "how", "into", "islam", "islamic", "its",
            "just", "like", "mean", "more", "need", "please", "quran", "quranic", "read", "say", "says",
            "should", "some", "tell", "that", "the", "them", "then", "there", "these", "this", "today",
            "understand", "want", "was", "were", "what", "when", "where", "which", "who", "why", "will",
            "with", "would", "you", "your", "verse", "verses", "meaning", "know", "feel", "feeling", "ayah", "ayahs", "ayat", "ayats", "hadith", "hadiths",
        ]
        var seen: Set<String> = []
        return input.split(whereSeparator: { !$0.isLetter }).compactMap { word -> String? in
            let value = String(word)
            guard (3...30).contains(value.count), !stop.contains(value) else { return nil }
            let term = synonyms[value] ?? value
            return seen.insert(term).inserted ? term : nil
        }
    }
}

public enum CompanionAnswer {
    public static let noEvidence = "I couldn’t find enough in the offline Quran sources to answer that reliably. Try a shorter topic or enter a Quran verse reference."
    public static let unavailableSource = "My offline library contains the Quran and an English translation. I don’t have a verified Hadith, Tafsir, or legal opinions collection to check that question. A qualified scholar can help with rulings and differences of opinion."
    public static let unsafeGeneration = "I couldn’t verify that explanation. You can read any retrieved passages below."

    public static func sourceLimitation(for question: String) -> String? {
        let pattern = #"\b(hadiths?|hadeeth|sunnah|tafsir|tafseer|fatwa|fiqh|isnad|bukhari|sahih|madhhabs?|scholarly disagreement|legal ruling)\b|\b(is|are) .{1,75} (halal|haram|permissible|forbidden)\b"#
        return question.range(of: pattern, options: [.regularExpression, .caseInsensitive]) == nil ? nil : unavailableSource
    }

    public static func asksForQuran(_ question: String) -> Bool {
        question.range(of: #"\b(quran|quranic|surah|ayahs?|ayats?|verses?)\b"#,
                       options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// Device capabilities and unclear source requests are answered without guessing.
    public static func directReply(for question: String, evidence: [QuranVerse]) -> String? {
        let text = question.lowercased()
        let about = #"^\s*(?:tell me (?:about|abt) (?:yourself|urself)|who (?:are you|r u)|what can (?:you|u) do|what are you|what can you help with)[?.!\s]*$"#
        if text.range(of: about, options: .regularExpression) != nil {
            return "I’m Deen Buddy, your private companion on this iPhone. We can talk through what’s on your mind, reflect together, or look up a Quran verse and read it in context. What would feel useful right now?"
        }
        if let limitation = sourceLimitation(for: question), !asksForQuran(question) { return limitation }
        guard asksForQuran(question), evidence.isEmpty else { return nil }
        if CompanionIntent.classify(question) == .reference {
            return "I couldn’t find that verse number. Try a surah and ayah like 94:5, or tell me the topic you’re looking for."
        }
        let note = sourceLimitation(for: question) == nil ? "" : " I can look up Quran verses here. Hadith verification isn’t available offline."
        return "Of course. What would you like the verses to speak to: patience, anxiety, forgiveness, or something else on your mind?" + note
    }

    public static func isBoilerplate(_ answer: String) -> Bool {
        let text = answer.lowercased()
        return ["i'm here to help", "i am here to help", "i’m here to help", "what can i assist you with",
                "how can i assist you", "let me know if there's anything you need"].contains { text.contains($0) }
    }

    /// Keeps a specific generated reply when only its closing sentence is boilerplate.
    public static func conversationReply(_ generated: String) -> String? {
        guard let validated = validated(generated) else { return nil }
        let stockClosing = #"(?i)\s*(?:how can i (?:assist|help) you(?: today)?|what can i (?:assist|help) you with|let me know if there['’]s anything you need)[.!?]*\s*$"#
        let reply = validated.replacingOccurrences(of: stockClosing, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let inventedIdentity = #"(?i)\b(?:my name is|my (?:childhood|parents|mother|father|family|personal memories)|i (?:grew up|was born))\b"#
        guard !reply.isEmpty, !isBoilerplate(reply),
              reply.range(of: inventedIdentity, options: .regularExpression) == nil else { return nil }
        return reply
    }

    public static func usefulFallback(question: String, previous: CompanionConversation.Turn?,
                                      evidence: [QuranVerse]) -> String {
        if let verse = evidence.first {
            return "Here’s a Quran passage to start with. “\(verse.translation)” Read it alongside its Arabic and reference below. What part would you like to explore?"
        }
        let text = question.lowercased()
        switch CompanionIntent.classify(question, previous: previous) {
        case .greeting:
            if text.contains("salam") || text.contains("salaam") { return "Wa alaikum assalam 🤍 How’s your day going?" }
            if text.contains("how are") { return "Thanks for asking. I’m here with you. How are you doing today?" }
            return "Hey 🤍 How’s your day going?"
        case .support:
            if text.contains("anx") || text.contains("worry") || text.contains("panic") {
                return "That sounds exhausting. Is there one thing you’re worried about right now, or is it more of a general feeling?"
            }
            return "That sounds heavy. You don’t have to explain it all at once. What’s been weighing on you most today?"
        case .islamic, .reference: return noEvidence
        case .everyday, .followUp:
            return "I didn’t quite catch what you’d like to talk through. Can you tell me a little more about the part that matters to you?"
        }
    }

    public static func prompt(
        question: String, mode: CompanionMode, previous: CompanionConversation.Turn?, evidence: [QuranVerse],
        personalContext: [String] = [], retrying: Bool = false
    ) -> String {
        let intent = CompanionIntent.classify(question, previous: previous)
        let role: String
        if !evidence.isEmpty {
            role = "Use the supplied Quran excerpts to answer directly in plain English. Explain their relevance in one or two sentences. If the excerpts do not answer the question, say so."
        } else if intent == .support {
            role = "Name the concern in the latest message. Reflect it with kindness, and ask one specific gentle question or offer one small optional step. Avoid medical or diagnostic claims."
        } else if intent == .greeting {
            role = "Reply naturally to the greeting, warmly and briefly. You may ask how their day is going."
        } else if intent == .islamic || intent == .reference {
            role = "Say briefly that you could not verify the answer in your offline Quran sources. Ask what they would like to explore."
        } else {
            role = "Answer the latest message directly in plain language. For follow-ups, continue the topic from the previous exchange. Avoid unsupported religious claims."
        }
        let excerpts = evidence.prefix(3).map { "Verified Quran translation: " + clean($0.translation, limit: 430) }
        let profile = personalContext.prefix(3).map { "Optional user-approved context: " + clean($0, limit: 140) }
        let retry = retrying ? ["Start with a specific response to the user’s words. Skip introductory offers of help."] : []
        let instructions = ([
            "You are Deen Buddy, an on-device AI companion. The user’s identity is separate from yours. You have no family, childhood, lived experience, or personal memories. Answer the latest message directly.",
            role,
            "Reply as the assistant in two to four short sentences. Keep track of who is affected. If the user says ‘my cat is sick,’ the cat is sick. Never repeat the user's wording as your answer. Ask at most one follow-up, only if useful.",
            "Only the app supplies citations. Do not invent verses, hadith, rulings, or facts about the user.",
        ] + retry + excerpts + profile).joined(separator: "\n")
        var history = ""
        if let previous, !CompanionIntent.needsImmediateSupport(previous.question),
           intent == .followUp || (intent == .everyday && previous.mode == .reflection) {
            history = "<|im_start|>user\n" + cleanQuestion(previous.question, limit: 160) + "<|im_end|>\n"
            let safeAnswer = previous.usedMemory != true && conversationReply(previous.answer) != nil
            let reply = safeAnswer ? clean(previous.answer, limit: 180) : "I’m following."
            history += "<|im_start|>assistant\n" + reply + "<|im_end|>\n"
        }
        return "<|im_start|>system\n" + instructions + "<|im_end|>\n" + history
            + "<|im_start|>user\n" + cleanQuestion(question, limit: 520) + "<|im_end|>\n"
            + "<|im_start|>assistant\n<think>\n\n</think>\n\n"
    }

    public static func validated(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let unsupported = #"(?i)(<\|[^>]*|</?think|\b(hadith|hadeeth|tafsir|bukhari|sahih|prophet said|according to surah)\b|\b(surah|ayah|verse)\s+\p{Nd}+\b|\p{Nd}{1,3}\s*[:：]\s*\p{Nd}{1,3}|\[\p{Nd}+\]|[“”"])"#
        guard !trimmed.isEmpty, trimmed.range(of: unsupported, options: .regularExpression) == nil else { return nil }
        return trimmed
    }

    private static func cleanQuestion(_ input: String, limit: Int) -> String {
        let reference = #"(?i)\b(?:quran\s+)?[0-9]{1,3}\s*:\s*[0-9]{1,3}\b"#
        return clean(input.replacingOccurrences(of: reference, with: "the provided passage", options: .regularExpression), limit: limit)
    }

    private static func clean(_ input: String, limit: Int) -> String {
        String(input.prefix(limit)).replacingOccurrences(of: "<", with: "‹")
            .replacingOccurrences(of: ">", with: "›").replacingOccurrences(of: "\0", with: "")
    }
}
