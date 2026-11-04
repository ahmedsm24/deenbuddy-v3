import Foundation
import Observation

/// App-wide state shared by the SwiftUI screens.
///
/// It lives in the package rather than the app target so it builds and is tested
/// on any platform with a Swift toolchain, not only in Xcode.
@MainActor
@Observable
public final class AppModel {
    public private(set) var namePreference: NamePreference
    public private(set) var isBirthdayPresentationPending: Bool
    public var selectedTab: AppTab = .home
    /// The most recent storage failure, if any. The app keeps working from memory.
    public private(set) var lastStorageError: DomainStoreError?

    private let dataStack: LocalDataStack
    private let personalization: PersonalizationService
    private let birthdayPresentation: BirthdayPresentationService
    private let now: @Sendable () -> Date

    public init(dataStack: LocalDataStack, now: @escaping @Sendable () -> Date = { Date() }) {
        self.dataStack = dataStack
        personalization = PersonalizationService(store: dataStack.privateStore)
        birthdayPresentation = BirthdayPresentationService(store: dataStack.privateStore)
        self.now = now

        let loaded = personalization.load()
        namePreference = loaded.preference
        lastStorageError = loaded.issue
        isBirthdayPresentationPending = birthdayPresentation.shouldPresent()
    }

    public var displayName: String { namePreference.displayName }
    public var greeting: String { Greeting.salaam(to: displayName) }

    /// Ends the one-time presentation. The presentation is dismissed even when
    /// saving fails, so it can never block use of the app (section 3.1).
    public func completeBirthdayPresentation(_ outcome: BirthdayPresentationOutcome, choosing preference: NamePreference? = nil) {
        if let preference {
            updateNamePreference(preference)
        }
        do {
            try birthdayPresentation.markCompleted(outcome, at: now())
        } catch {
            lastStorageError = error as? DomainStoreError
                ?? .writeFailed(recordKey: BirthdayPresentationRecord.recordKey, reason: String(describing: error))
        }
        isBirthdayPresentationPending = false
    }

    /// Applies the preference immediately and persists it.
    public func updateNamePreference(_ preference: NamePreference) {
        namePreference = preference
        do {
            try personalization.save(preference)
        } catch {
            lastStorageError = error as? DomainStoreError
                ?? .writeFailed(recordKey: NamePreference.recordKey, reason: String(describing: error))
        }
    }

    public func clearStorageError() {
        lastStorageError = nil
    }

    /// Deletes everything Deen Buddy has stored on this iPhone (approved
    /// decision 13). If the birthday presentation has already run, its record is
    /// then written again as it was, so erasing data never brings the
    /// attribution back (approved decision 12). No screen calls this yet; the
    /// data controls arrive in Checkpoint 2.
    public func eraseAllData() {
        let presentation = try? dataStack.privateStore.load(BirthdayPresentationRecord.self)
        do {
            try dataStack.deleteAllData()
        } catch {
            lastStorageError = error as? DomainStoreError
                ?? .deleteFailed(recordKey: "*", reason: String(describing: error))
        }
        if !isBirthdayPresentationPending {
            do {
                try birthdayPresentation.markCompleted(
                    presentation?.outcome ?? .finished,
                    at: presentation?.completedAt ?? now()
                )
            } catch {
                lastStorageError = error as? DomainStoreError
                    ?? .writeFailed(recordKey: BirthdayPresentationRecord.recordKey, reason: String(describing: error))
            }
        }
        namePreference = personalization.load().preference
    }
}
