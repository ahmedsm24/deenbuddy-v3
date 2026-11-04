import Foundation

/// A span of days Hamna excuses from prayer tracking, or on which she pauses one
/// shared habit (approved decision 3).
///
/// Excusals exist only because she chose to record them. Nothing in Deen Buddy
/// may suggest, create, or predict one from gaps or patterns in tracking data,
/// and excusing prayer never pauses a shared habit on her behalf: pausing a
/// shared habit is always its own, separate choice.
public struct Excusal: Codable, Hashable, Sendable, Identifiable {
    public enum Scope: Codable, Hashable, Sendable {
        /// Prayer tracking (Checkpoint 2). Never shared in any form.
        case prayerTracking
        /// One shared habit. A partner can learn only that it is paused on these days.
        case sharedHabit(id: UUID)
    }

    public enum ValidationError: Error, Equatable, Sendable {
        case lastDayBeforeFirstDay
        case tooManyDays
        case noteTooLong
    }

    public static let maximumDays = 366
    public static let maximumNoteLength = 280

    public let id: UUID
    public var scope: Scope
    public var firstDay: LogicalDay
    public var lastDay: LogicalDay
    /// An optional reason or note in her own words. It never leaves this iPhone.
    public var privateNote: String?

    public init(id: UUID = UUID(), scope: Scope, firstDay: LogicalDay, lastDay: LogicalDay, privateNote: String? = nil) {
        self.id = id
        self.scope = scope
        self.firstDay = firstDay
        self.lastDay = lastDay
        self.privateNote = privateNote
    }

    public func contains(_ day: LogicalDay) -> Bool {
        firstDay <= day && day <= lastDay
    }

    public func validate() throws {
        guard firstDay <= lastDay else { throw ValidationError.lastDayBeforeFirstDay }
        guard firstDay.days(until: lastDay) < Self.maximumDays else { throw ValidationError.tooManyDays }
        if let privateNote, privateNote.count > Self.maximumNoteLength {
            throw ValidationError.noteTooLong
        }
    }

    /// What a partner may receive about this excusal: nothing for prayer
    /// tracking, and for a shared habit only which days it is paused.
    public func pauseNotice(from participant: ParticipantID) -> HabitPauseNotice? {
        guard case let .sharedHabit(habitID) = scope else { return nil }
        return HabitPauseNotice(id: id, habitID: habitID, participant: participant, firstDay: firstDay, lastDay: lastDay)
    }
}

/// Every excusal Hamna has recorded. Domain A only; the app does not write it
/// until prayer tracking (Checkpoint 2) and Together (Checkpoint 3) use it.
public struct ExcusalLog: PrivateRecord, Equatable {
    public static let recordKey = "tracking.excusals"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.excusedDays]

    public var excusals: [Excusal]

    public init(excusals: [Excusal] = []) {
        self.excusals = excusals
    }

    public func isExcused(_ day: LogicalDay, for scope: Excusal.Scope) -> Bool {
        excusals.contains { $0.scope == scope && $0.contains(day) }
    }
}
