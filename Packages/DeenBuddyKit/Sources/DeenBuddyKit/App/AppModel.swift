// Packages/DeenBuddyKit/Sources/DeenBuddyKit/App/AppModel.swift
import Foundation
import Observation

@MainActor
@Observable
public final class AppModel {
    public private(set) var namePreference: NamePreference
    public private(set) var theme: AppTheme = .warmIvory
    public private(set) var experience: Experience = .default
    public private(set) var isBirthdayPresentationPending: Bool
    public private(set) var isAppTourPending = false
    public var selectedTab: AppTab = .home
    public private(set) var dataGeneration = UUID()
    public private(set) var lastStorageError: DomainStoreError?

    private let dataStack: LocalDataStack
    private let personalization: PersonalizationService
    private let birthdayPresentation: BirthdayPresentationService
    private let now: @Sendable () -> Date
    private var pendingName: NamePreference?
    private var pendingBirthday: BirthdayPresentationRecord?

    public init(dataStack: LocalDataStack, now: @escaping @Sendable () -> Date = { Date() }) {
        self.dataStack = dataStack
        personalization = PersonalizationService(store: dataStack.privateStore)
        birthdayPresentation = BirthdayPresentationService(store: dataStack.privateStore)
        self.now = now

        let loaded = personalization.load()
        namePreference = loaded.preference
        lastStorageError = loaded.issue
        isBirthdayPresentationPending = birthdayPresentation.shouldPresent()
        do { isAppTourPending = try dataStack.privateStore.load(AppTourRecord.self) == nil }
        catch { reportReadError(error, key: AppTourRecord.recordKey) }
        loadAppearance()
    }

    public var isDedicationUpdate: Bool { birthdayPresentation.isDedicationUpdate() }

    public var togetherStore: DomainStore<SharedDomain> { dataStack.sharedStore }
    public var personalStore: DomainStore<PrivateDomain> { dataStack.privateStore }

    public func dataInventory() throws -> DataInventory { try dataStack.inventory() }

    public func exportData() throws -> Data { try dataStack.exportDocument(exportedAt: now()) }

    public private(set) var prayerLogRevision = 0

    public func updatePrayerLog(_ edit: (inout PrayerHistory) -> Void) throws {
        var history = try personalStore.load(PrayerHistory.self) ?? PrayerHistory()
        edit(&history)
        try personalStore.save(history)
        prayerLogRevision += 1
    }

    public var displayName: String { namePreference.displayName }
    public var greeting: String { Greeting.salaam(to: displayName) }
    public var canRetryStorage: Bool { pendingName != nil || pendingBirthday != nil || lastStorageError?.isReadFailure == true }

    /// Saving issues must never trap the recipient in the gift presentation.
    public func completeBirthdayPresentation(_ outcome: BirthdayPresentationOutcome, choosing preference: NamePreference? = nil) {
        if let preference { updateNamePreference(preference) }
        pendingBirthday = BirthdayPresentationRecord(outcome: outcome, completedAt: now())
        isBirthdayPresentationPending = false
        savePendingBirthday()
    }

    public func completeAppTour() {
        guard isAppTourPending else { return }
        isAppTourPending = false
        do { try dataStack.privateStore.save(AppTourRecord(completedAt: now())) }
        catch { lastStorageError = writeError(error, key: AppTourRecord.recordKey) }
    }

    public func updateNamePreference(_ preference: NamePreference) {
        namePreference = preference
        pendingName = preference
        savePendingName()
    }

    public func selectTheme(_ newTheme: AppTheme) {
        do {
            try dataStack.privateStore.save(ThemePreference(theme: newTheme))
            theme = newTheme
            if !canRetryStorage { lastStorageError = nil }
        } catch {
            lastStorageError = writeError(error, key: ThemePreference.recordKey)
        }
    }

    public func selectExperience(_ newExperience: Experience) {
        do {
            try dataStack.privateStore.save(ExperiencePreference(experience: newExperience))
            experience = newExperience
            if !canRetryStorage { lastStorageError = nil }
        } catch {
            lastStorageError = writeError(error, key: ExperiencePreference.recordKey)
        }
    }

    public func clearStorageError() {
        lastStorageError = nil
    }

    public func retryStorage() {
        if pendingName != nil || pendingBirthday != nil {
            lastStorageError = nil
            savePendingName()
            savePendingBirthday()
        } else if lastStorageError?.isReadFailure == true {
            let loaded = personalization.load()
            namePreference = loaded.preference
            lastStorageError = loaded.issue
            loadAppearance()
        }
    }

    /// The gift marker must survive any interruption after deletion starts.
    @discardableResult
    public func eraseAllData() -> Bool {
        do {
            if !isBirthdayPresentationPending, let pendingBirthday {
                try birthdayPresentation.markCompleted(pendingBirthday.outcome, at: pendingBirthday.completedAt)
                self.pendingBirthday = nil
            }
            try dataStack.deleteAllData(preservingBirthdayCompletion: !isBirthdayPresentationPending || isDedicationUpdate)
            pendingName = nil
            lastStorageError = nil
            namePreference = .initial
            theme = .warmIvory
            experience = .default
            selectedTab = .home
            isAppTourPending = true
            dataGeneration = UUID()
            return true
        } catch {
            lastStorageError = error as? DomainStoreError
                ?? .deleteFailed(recordKey: "*", reason: String(describing: error))
            return false
        }
    }

    private func savePendingName() {
        guard let pendingName else { return }
        do {
            try personalization.save(pendingName)
            self.pendingName = nil
            if pendingBirthday == nil { lastStorageError = nil }
        } catch {
            lastStorageError = writeError(error, key: NamePreference.recordKey)
        }
    }

    private func savePendingBirthday() {
        guard let pendingBirthday else { return }
        do {
            try birthdayPresentation.markCompleted(pendingBirthday.outcome, at: pendingBirthday.completedAt)
            self.pendingBirthday = nil
            if pendingName == nil { lastStorageError = nil }
        } catch {
            lastStorageError = writeError(error, key: BirthdayPresentationRecord.recordKey)
        }
    }

    private func loadAppearance() {
        do {
            theme = try dataStack.privateStore.load(ThemePreference.self)?.theme ?? .warmIvory
        } catch {
            reportReadError(error, key: ThemePreference.recordKey)
        }
        do {
            experience = try dataStack.privateStore.load(ExperiencePreference.self)?.experience ?? .default
        } catch {
            reportReadError(error, key: ExperiencePreference.recordKey)
        }
    }

    private func reportReadError(_ error: Error, key: String) {
        if lastStorageError == nil {
            lastStorageError = error as? DomainStoreError ?? .unreadable(recordKey: key, reason: String(describing: error))
        }
    }

    private func writeError(_ error: Error, key: String) -> DomainStoreError {
        error as? DomainStoreError ?? .writeFailed(recordKey: key, reason: String(describing: error))
    }
}
