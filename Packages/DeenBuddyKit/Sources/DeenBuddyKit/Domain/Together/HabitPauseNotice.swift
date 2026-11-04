import Foundation

/// What a partner learns when a participant pauses a shared habit: which habit
/// and which days, nothing more (approved decision 3).
///
/// It has no field for a reason, a note, or whether the days were excused, so
/// none of these can be shared, and an excused day looks like any other pause.
/// Paused days neither advance nor break the shared streak when the habit's
/// rules say so (`SharedHabitRules.pausePreservesStreak`). `ExcusalTests` pins
/// the encoded field list.
public struct HabitPauseNotice: Codable, Hashable, Sendable, Identifiable {
    public static let currentVersion = 1

    public let id: UUID
    public let habitID: UUID
    public let participant: ParticipantID
    public let firstDay: LogicalDay
    public let lastDay: LogicalDay
    public let version: Int

    public init(
        id: UUID = UUID(),
        habitID: UUID,
        participant: ParticipantID,
        firstDay: LogicalDay,
        lastDay: LogicalDay,
        version: Int = HabitPauseNotice.currentVersion
    ) {
        self.id = id
        self.habitID = habitID
        self.participant = participant
        self.firstDay = firstDay
        self.lastDay = lastDay
        self.version = version
    }

    public func covers(_ day: LogicalDay) -> Bool {
        firstDay <= day && day <= lastDay
    }
}
