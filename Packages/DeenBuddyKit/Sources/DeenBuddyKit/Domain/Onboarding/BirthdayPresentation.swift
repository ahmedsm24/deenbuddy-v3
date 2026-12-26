import Foundation

public enum BirthdayPresentationOutcome: String, Codable, Sendable {
    case finished
    case skipped
}

/// Written once, when the first-launch presentation is finished or skipped.
public struct BirthdayPresentationRecord: PrivateRecord, Equatable {
    public static let recordKey = "onboarding.birthday-presentation"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.personalPreferences]

    public static let currentDedicationRevision = 2
    public let dedicationRevision: Int?
    public let outcome: BirthdayPresentationOutcome
    public let completedAt: Date

    public init(outcome: BirthdayPresentationOutcome, completedAt: Date) {
        dedicationRevision = Self.currentDedicationRevision
        self.outcome = outcome
        self.completedAt = completedAt
    }
}

/// Decides whether the one-time presentation (and its attribution) is shown.
///
/// The record is written only on completion, so any existing file, including
/// one that is unreadable or corrupted, means the presentation already ran and
/// must not be shown again.
public struct BirthdayPresentationService: Sendable {
    private let store: DomainStore<PrivateDomain>

    public init(store: DomainStore<PrivateDomain>) {
        self.store = store
    }

    public func shouldPresent() -> Bool {
        do {
            guard let record = try store.load(BirthdayPresentationRecord.self) else { return true }
            return (record.dedicationRevision ?? 0) < BirthdayPresentationRecord.currentDedicationRevision
        } catch {
            return false
        }
    }

    public func isDedicationUpdate() -> Bool {
        guard let record = try? store.load(BirthdayPresentationRecord.self) else { return false }
        return (record.dedicationRevision ?? 0) < BirthdayPresentationRecord.currentDedicationRevision
    }

    public func markCompleted(_ outcome: BirthdayPresentationOutcome, at date: Date) throws {
        try store.save(BirthdayPresentationRecord(outcome: outcome, completedAt: date), savedAt: date)
    }
}
