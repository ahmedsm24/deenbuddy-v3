import Foundation

public struct PersonalizationService: Sendable {
    private let store: DomainStore<PrivateDomain>

    public init(store: DomainStore<PrivateDomain>) {
        self.store = store
    }

    /// The stored preference, or the initial preference when nothing usable is stored.
    ///
    /// A store error is returned alongside the fallback so the caller can surface
    /// it. Nothing is written here, so an unreadable or corrupted file is never
    /// overwritten without an explicit user change.
    public func load() -> (preference: NamePreference, issue: DomainStoreError?) {
        do {
            return (try store.load(NamePreference.self) ?? .initial, nil)
        } catch let error as DomainStoreError {
            return (.initial, error)
        } catch {
            return (.initial, .unreadable(recordKey: NamePreference.recordKey, reason: String(describing: error)))
        }
    }

    public func save(_ preference: NamePreference) throws {
        try store.save(preference)
    }
}
