import Foundation

public struct SharedStreakSummary: Codable, Hashable, Sendable {
    public let current: Int
    public let longest: Int

    public init(current: Int, longest: Int) {
        self.current = current
        self.longest = longest
    }
}

/// Everything the shared dashboard (section 7.6) displays.
///
/// In Checkpoint 1 the only source is `example(today:)`, which the Together
/// screen labels as an example. This type is not a `DomainRecord`, so example
/// data cannot be persisted or serialized for a partner.
public struct TogetherDashboardSnapshot: Hashable, Sendable {
    public struct HabitProgress: Hashable, Sendable, Identifiable {
        public let id: UUID
        public let name: String
        public let kind: SharedHabitKind
        public let youCompletedToday: Bool
        public let partnerCompletedToday: Bool
        public let streak: SharedStreakSummary
    }

    public struct DayConsistency: Hashable, Sendable, Identifiable {
        public let day: LogicalDay
        public let bothCompleted: Bool

        public var id: LogicalDay { day }
    }

    public struct Milestone: Hashable, Sendable {
        public let title: String
        public let daysRemaining: Int
    }

    public struct ChallengeProgress: Hashable, Sendable {
        public let title: String
        public let dayNumber: Int
        public let totalDays: Int
    }

    public let isExample: Bool
    public let partnerName: String
    public let habits: [HabitProgress]
    public let sharedStreak: SharedStreakSummary
    /// The last seven logical days, oldest first.
    public let week: [DayConsistency]
    public let upcomingMilestone: Milestone?
    public let activeChallenge: ChallengeProgress?

    public var weeklyCompletedDays: Int {
        week.filter(\.bothCompleted).count
    }

    public static func example(today: LogicalDay) -> TogetherDashboardSnapshot {
        let pattern = [true, true, false, true, true, true, false]
        let week = pattern.enumerated().map { offset, completed in
            DayConsistency(day: today.adding(days: offset - (pattern.count - 1)), bothCompleted: completed)
        }
        return TogetherDashboardSnapshot(
            isExample: true,
            partnerName: "Your partner",
            habits: [
                HabitProgress(
                    id: UUID(), name: "Read Quran", kind: .quranReading,
                    youCompletedToday: true, partnerCompletedToday: true,
                    streak: SharedStreakSummary(current: 12, longest: 21)
                ),
                HabitProgress(
                    id: UUID(), name: "Morning adhkar", kind: .dhikr,
                    youCompletedToday: true, partnerCompletedToday: false,
                    streak: SharedStreakSummary(current: 4, longest: 9)
                ),
                HabitProgress(
                    id: UUID(), name: "Evening walk", kind: .walking,
                    youCompletedToday: false, partnerCompletedToday: true,
                    streak: SharedStreakSummary(current: 2, longest: 6)
                ),
            ],
            sharedStreak: SharedStreakSummary(current: 12, longest: 21),
            week: week,
            upcomingMilestone: Milestone(title: "14 days of Quran together", daysRemaining: 2),
            activeChallenge: ChallengeProgress(title: "7 days of gratitude", dayNumber: 4, totalDays: 7)
        )
    }
}
