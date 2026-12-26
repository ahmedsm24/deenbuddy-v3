import Foundation

/// The app's on-device storage: one store per data domain under a common root.
///
/// ```
/// <root>/Private/<recordKey>.json   Domain A
/// <root>/Shared/<recordKey>.json    Domain B
/// ```
public struct LocalDataStack: Sendable {
    public let rootDirectory: URL
    public let privateStore: DomainStore<PrivateDomain>
    public let sharedStore: DomainStore<SharedDomain>

    public init(rootDirectory: URL) {
        self.rootDirectory = rootDirectory
        privateStore = DomainStore(
            directory: rootDirectory.appendingPathComponent(DataDomainKind.private.directoryName, isDirectory: true)
        )
        sharedStore = DomainStore(
            directory: rootDirectory.appendingPathComponent(DataDomainKind.shared.directoryName, isDirectory: true)
        )
    }

    public func prepareRoot() throws {
        try FileManager.default.createDirectory(at: privateStore.directory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: sharedStore.directory, withIntermediateDirectories: true)
    }

    /// `<Application Support>/DeenBuddy`, created if needed.
    public static func defaultRootDirectory() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let root = base.appendingPathComponent("DeenBuddy", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }
}
