import Foundation

/// An established, mutually accepted partner connection (section 7.1).
/// Pairing and authentication arrive in Checkpoint 3.
public struct PartnerConnection: Codable, Hashable, Sendable {
    public let connectionID: UUID
    public let localParticipant: ParticipantID
    public let partnerParticipant: ParticipantID
    /// The name the partner chose to share, nothing more.
    public var partnerDisplayName: String
    public let establishedAt: Date

    public init(
        connectionID: UUID = UUID(),
        localParticipant: ParticipantID,
        partnerParticipant: ParticipantID,
        partnerDisplayName: String,
        establishedAt: Date
    ) {
        self.connectionID = connectionID
        self.localParticipant = localParticipant
        self.partnerParticipant = partnerParticipant
        self.partnerDisplayName = partnerDisplayName
        self.establishedAt = establishedAt
    }
}

public enum TogetherConnectionState: Hashable, Sendable {
    case notConnected
    case connected(PartnerConnection)
}

/// All Domain B state for the single supported partner connection, persisted as
/// one shared record. In Checkpoint 1 the app never writes it; it exists so the
/// persistence and serialization boundaries are exercised by tests.
public struct TogetherLedger: SharedRecord, Equatable {
    public static let recordKey = "together.ledger"
    public static let schemaVersion = 1
    public static let dataCategories = DataCategoryCatalog.sharedCategories

    public var connection: PartnerConnection?
    public var habits: [SharedHabitDefinition]
    public var completionEvents: [HabitCompletionEvent]
    public var pauseNotices: [HabitPauseNotice]
    public var challenges: [SharedChallenge]
    public var encouragements: [EncouragementMessage]

    public init(
        connection: PartnerConnection? = nil,
        habits: [SharedHabitDefinition] = [],
        completionEvents: [HabitCompletionEvent] = [],
        pauseNotices: [HabitPauseNotice] = [],
        challenges: [SharedChallenge] = [],
        encouragements: [EncouragementMessage] = []
    ) {
        self.connection = connection
        self.habits = habits
        self.completionEvents = completionEvents
        self.pauseNotices = pauseNotices
        self.challenges = challenges
        self.encouragements = encouragements
    }

    public var connectionState: TogetherConnectionState {
        connection.map(TogetherConnectionState.connected) ?? .notConnected
    }
}
