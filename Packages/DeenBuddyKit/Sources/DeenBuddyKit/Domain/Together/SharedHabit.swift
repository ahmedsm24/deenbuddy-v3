import Foundation

/// Opaque participant identifier. Random, and never derived from a name, email,
/// phone number, or device identifier.
public struct ParticipantID: RawRepresentable, Codable, Hashable, Sendable {
    public let rawValue: UUID

    public init(rawValue: UUID) {
        self.rawValue = rawValue
    }

    public static func random() -> ParticipantID {
        ParticipantID(rawValue: UUID())
    }
}

public enum SharedHabitKind: String, Codable, CaseIterable, Sendable {
    case quranReading
    case dhikr
    case islamicLearning
    case gratitude
    case charity
    case reflection
    case reading
    case walking
    case exercise
    case healthyRoutine
    case custom
}

public enum HabitSchedule: Codable, Hashable, Sendable {
    case daily
    case weekly(days: Set<Weekday>)

    public func isScheduled(on day: LogicalDay) -> Bool {
        switch self {
        case .daily: true
        case let .weekly(days): days.contains(day.weekday)
        }
    }
}

public enum SharedHabitStatus: String, Codable, Sendable {
    /// Proposed by one participant and waiting for the other (section 7.3).
    case proposed
    /// Accepted by both participants.
    case active
    case declined
    case paused
}

/// Agreed completion, pause, and streak rules. The final semantics, including
/// time zones, missed days, and rule changes, are defined in Checkpoint 3.
public struct SharedHabitRules: Codable, Hashable, Sendable {
    /// Each participant must record this many completions for the same scheduled day.
    public var completionsRequiredPerParticipant: Int
    /// Paused days neither advance nor break the shared streak.
    public var pausePreservesStreak: Bool

    public init(completionsRequiredPerParticipant: Int = 1, pausePreservesStreak: Bool = true) {
        self.completionsRequiredPerParticipant = completionsRequiredPerParticipant
        self.pausePreservesStreak = pausePreservesStreak
    }
}

public enum HabitVisibility: String, Codable, Sendable {
    /// The partner sees only whether a scheduled day was completed: no notes,
    /// counts, times of day, or locations.
    case completionStatusOnly
}

/// A suggested reminder time both participants see. Each participant's own
/// reminder settings remain private preferences.
public struct ReminderTime: Codable, Hashable, Sendable {
    public let hour: Int
    public let minute: Int

    public init?(hour: Int, minute: Int) {
        guard (0..<24).contains(hour), (0..<60).contains(minute) else {
            return nil
        }
        self.hour = hour
        self.minute = minute
    }
}

/// A habit both participants agreed to build together (section 7.2).
public struct SharedHabitDefinition: Codable, Hashable, Sendable, Identifiable {
    public static let maximumNameLength = 60
    public static let maximumSummaryLength = 280

    public let id: UUID
    /// Increases with every accepted modification so both devices can tell rule versions apart.
    public var revision: Int
    public var name: String
    public var summary: String
    public var kind: SharedHabitKind
    public var schedule: HabitSchedule
    public var startDay: LogicalDay
    public var rules: SharedHabitRules
    public var visibility: HabitVisibility
    public var suggestedReminder: ReminderTime?
    public var status: SharedHabitStatus
    public let proposedBy: ParticipantID

    public init(
        id: UUID = UUID(),
        revision: Int = 1,
        name: String,
        summary: String = "",
        kind: SharedHabitKind,
        schedule: HabitSchedule = .daily,
        startDay: LogicalDay,
        rules: SharedHabitRules = SharedHabitRules(),
        visibility: HabitVisibility = .completionStatusOnly,
        suggestedReminder: ReminderTime? = nil,
        status: SharedHabitStatus = .proposed,
        proposedBy: ParticipantID
    ) {
        self.id = id
        self.revision = revision
        self.name = name
        self.summary = summary
        self.kind = kind
        self.schedule = schedule
        self.startDay = startDay
        self.rules = rules
        self.visibility = visibility
        self.suggestedReminder = suggestedReminder
        self.status = status
        self.proposedBy = proposedBy
    }

    public enum ValidationError: Error, Equatable, Sendable {
        case emptyName
        case nameTooLong
        case summaryTooLong
        case invalidRevision
        case invalidCompletionRequirement
        case emptyWeeklySchedule
    }

    public func validate() throws {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw ValidationError.emptyName }
        guard trimmedName.count <= Self.maximumNameLength else { throw ValidationError.nameTooLong }
        guard summary.count <= Self.maximumSummaryLength else { throw ValidationError.summaryTooLong }
        guard revision >= 1 else { throw ValidationError.invalidRevision }
        guard (1...10).contains(rules.completionsRequiredPerParticipant) else {
            throw ValidationError.invalidCompletionRequirement
        }
        if case let .weekly(days) = schedule, days.isEmpty {
            throw ValidationError.emptyWeeklySchedule
        }
    }
}
