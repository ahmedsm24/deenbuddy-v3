// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Together/TogetherInvitation.swift
import Foundation

public struct TogetherInvitation: Equatable, Sendable {
    public let code: String

    public init?(_ raw: String) {
        let token = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard token.utf8.count == 43, token.utf8.allSatisfy({
            (65...90).contains($0) || (97...122).contains($0) || (48...57).contains($0) || $0 == 45 || $0 == 95
        }) else { return nil }
        self.code = token
    }

    public static func parse(_ url: URL, host: String?, allowDevelopment: Bool) -> Self? {
        guard let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.user == nil, parts.password == nil, parts.port == nil,
              parts.query == nil else { return nil }
        if parts.scheme == "https", let host, parts.host?.lowercased() == host.lowercased(), parts.path == "/together/invite" {
            return parts.fragment.flatMap(Self.init)
        }
        if allowDevelopment, parts.scheme == "deenbuddy-dev", parts.host == "together", parts.path == "/invite" {
            return parts.fragment.flatMap(Self.init)
        }
        return nil
    }

    public func shareURL(host: String?, allowDevelopment: Bool) -> URL? {
        var parts = URLComponents()
        if let host, !host.isEmpty {
            parts.scheme = "https"
            parts.host = host
            parts.path = "/together/invite"
        } else if allowDevelopment {
            parts.scheme = "deenbuddy-dev"
            parts.host = "together"
            parts.path = "/invite"
        } else {
            return nil
        }
        parts.fragment = code
        return parts.url
    }
}
