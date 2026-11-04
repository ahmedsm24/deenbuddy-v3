import Foundation

/// The two data domains from section 8 of the V3 directive.
public enum DataDomainKind: String, Codable, Sendable, CaseIterable {
    /// Domain A: local only, never partner-synchronized.
    case `private`
    /// Domain B: only information both participants explicitly authorized for sharing.
    case shared

    /// Directory name under the app's data root. Each domain has its own directory.
    public var directoryName: String {
        switch self {
        case .private: "Private"
        case .shared: "Shared"
        }
    }

    /// iOS Data Protection class applied to files written for this domain.
    ///
    /// Shared state uses "until first user authentication" so future background
    /// synchronization can read it while the device is locked; private records use
    /// complete protection and are unreadable while the device is locked.
    public var fileProtection: FileProtectionLevel {
        switch self {
        case .private: .complete
        case .shared: .completeUntilFirstUserAuthentication
        }
    }
}

public enum FileProtectionLevel: String, Codable, Sendable {
    case complete
    case completeUntilFirstUserAuthentication
}

/// Phantom type that tags records and stores with exactly one data domain.
public protocol DataDomain: Sendable {
    static var kind: DataDomainKind { get }
}

public enum PrivateDomain: DataDomain {
    public static var kind: DataDomainKind { .private }
}

public enum SharedDomain: DataDomain {
    public static var kind: DataDomainKind { .shared }
}
