// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Data/SharedOutbound.swift
import Foundation

/// The outbound projection accepts individual event types. Storage records,
/// including the ledger, never cross this interface.
public enum SharedOutbound {
    public static func completion(_ event: HabitCompletionEvent) throws -> Data {
        try RecordCoding.makeEncoder().encode(Completion(
            id: event.id,
            habitID: event.habitID,
            habitRevision: event.habitRevision,
            logicalDay: event.logicalDay,
            version: event.version
        ))
    }

    public static func pause(_ notice: HabitPauseNotice) throws -> Data {
        try RecordCoding.makeEncoder().encode(Pause(
            id: notice.id,
            habitID: notice.habitID,
            firstDay: notice.firstDay,
            lastDay: notice.lastDay,
            version: notice.version
        ))
    }

    public static func encouragement(_ message: EncouragementMessage) throws -> Data {
        try RecordCoding.makeEncoder().encode(Encouragement(id: message.id, template: message.template))
    }

    // The transport must bind the actor to the authenticated session.
    private struct Completion: Encodable {
        let id: UUID
        let habitID: UUID
        let habitRevision: Int
        let logicalDay: LogicalDay
        let version: Int
    }

    private struct Pause: Encodable {
        let id: UUID
        let habitID: UUID
        let firstDay: LogicalDay
        let lastDay: LogicalDay
        let version: Int
    }

    private struct Encouragement: Encodable {
        let id: UUID
        let template: EncouragementTemplate
    }
}
