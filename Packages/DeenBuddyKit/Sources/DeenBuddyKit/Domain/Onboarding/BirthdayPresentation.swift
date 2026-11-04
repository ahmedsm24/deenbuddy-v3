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

    public let outcome: BirthdayPresentationOutcome
    public let completedAt: Date

    public init(outcome: BirthdayPresentationOutcome, completedAt: Date) {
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
            return try store.load(BirthdayPresentationRecord.self) == nil
        } catch {
            return false
        }
    }

    public func markCompleted(_ outcome: BirthdayPresentationOutcome, at date: Date) throws {
        try store.save(BirthdayPresentationRecord(outcome: outcome, completedAt: date), savedAt: date)
    }

    /// Debug builds only: lets testers replay the presentation.
    public func resetForTesting() throws {
        try store.delete(BirthdayPresentationRecord.self)
    }
}
