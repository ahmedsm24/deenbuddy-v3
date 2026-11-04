import Foundation

/// One participant's completion of a shared habit for one logical day (section 7.4).
///
/// It deliberately carries nothing else: no notes, counts, location, or device
/// details. `TogetherModelTests` pins the encoded field list.
public struct HabitCompletionEvent: Codable, Hashable, Sendable, Identifiable {
    public static let currentVersion = 1

    /// Unique per event; receivers use it to process each event at most once.
    public let id: UUID
    public let habitID: UUID
    /// Revision of the habit definition the participant completed against.
    public let habitRevision: Int
    public let participant: ParticipantID
    /// The scheduled day this completion counts toward.
    public let logicalDay: LogicalDay
    public let recordedAt: Date
    /// IANA identifier of the recording device's time zone, for example "America/Chicago".
    public let timeZoneIdentifier: String
    public let version: Int

    public init(
        id: UUID = UUID(),
        habitID: UUID,
        habitRevision: Int,
        participant: ParticipantID,
        logicalDay: LogicalDay,
        recordedAt: Date,
        timeZone: TimeZone,
        version: Int = HabitCompletionEvent.currentVersion
    ) {
        self.id = id
        self.habitID = habitID
        self.habitRevision = habitRevision
        self.participant = participant
        self.logicalDay = logicalDay
        self.recordedAt = recordedAt
        self.timeZoneIdentifier = timeZone.identifier
        self.version = version
    }
}
