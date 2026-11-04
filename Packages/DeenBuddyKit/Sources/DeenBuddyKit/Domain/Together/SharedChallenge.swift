import Foundation

public enum ChallengeDuration: Codable, Hashable, Sendable {
    case sevenDays
    case thirtyDays
    case custom(days: Int)

    public static let customRange = 2...365

    public var days: Int {
        switch self {
        case .sevenDays: 7
        case .thirtyDays: 30
        case let .custom(days): days
        }
    }
}

public enum SharedChallengeStatus: String, Codable, Sendable {
    case proposed
    case active
    case completed
    case ended
}

/// A time-boxed goal over one or more shared habits (section 7.8).
public struct SharedChallenge: Codable, Hashable, Sendable, Identifiable {
    public let id: UUID
    public var title: String
    public var goal: String
    public var habitIDs: [UUID]
    public var duration: ChallengeDuration
    public var startDay: LogicalDay
    public var status: SharedChallengeStatus

    public init(
        id: UUID = UUID(),
        title: String,
        goal: String,
        habitIDs: [UUID],
        duration: ChallengeDuration,
        startDay: LogicalDay,
        status: SharedChallengeStatus = .proposed
    ) {
        self.id = id
        self.title = title
        self.goal = goal
        self.habitIDs = habitIDs
        self.duration = duration
        self.startDay = startDay
        self.status = status
    }

    /// Last day of the challenge, inclusive.
    public var endDay: LogicalDay {
        startDay.adding(days: duration.days - 1)
    }

    public enum ValidationError: Error, Equatable, Sendable {
        case emptyTitle
        case noHabits
        case durationOutOfRange
    }

    public func validate() throws {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw ValidationError.emptyTitle }
        guard !habitIDs.isEmpty else { throw ValidationError.noHabits }
        if case let .custom(days) = duration, !ChallengeDuration.customRange.contains(days) {
            throw ValidationError.durationOutOfRange
        }
    }
}
