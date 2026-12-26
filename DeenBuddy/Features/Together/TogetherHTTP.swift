// DeenBuddy/Features/Together/TogetherHTTP.swift
import DeenBuddyKit
import Foundation

struct TogetherHTTP {
    struct Failure: Error {
        let status: Int
        let code: String
    }

    struct Session: Codable {
        let token: String
        let accountId: String
    }

    struct Nonce: Decodable { let nonce: String }
    struct PairResponse: Decodable { let pair: TogetherPair? }
    struct InvitationResponse: Decodable { let pair: TogetherPair; let invitation: String }
    struct Acknowledgment: Decodable { let cursor: Int }
    struct StateResponse: Decodable { let state: String }

    private struct ErrorResponse: Decodable { let error: String }
    private struct SignIn: Encodable { let nonce: String; let identityToken: String; let authorizationCode: String }
    private struct DeviceProof: Encodable {
        let nonce: String
        let publicKey: String
        let signature: String
        let enrollment: String
    }
    private struct PublicKey: Encodable { let publicKey: String }
    private struct Decline: Encodable { let invitation: String }
    private struct Accept: Encodable { let invitation: String; let publicKey: String }
    private struct Verify: Encodable { let fingerprint: String; let revision: Int }
    private struct Consent: Encodable { let categories: [TogetherCategory]; let revision: Int }
    private struct Revision: Encodable { let revision: Int }

    let endpoint: URL
    private let client: URLSession

    static var configuredEndpoint: URL? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "DeenBuddyTogetherURL") as? String,
              let parts = URLComponents(string: raw), parts.scheme == "https", let host = parts.host, !host.isEmpty,
              parts.user == nil, parts.password == nil, parts.query == nil, parts.fragment == nil,
              parts.port == nil || parts.port == 443,
              parts.path.isEmpty || parts.path == "/" else { return nil }
        return parts.url
    }

    static var usesAppleSignIn: Bool {
        Bundle.main.object(forInfoDictionaryKey: "DeenBuddyTogetherAuth") as? String == "apple"
    }

    var signingOrigin: String {
        guard var origin = URLComponents(url: endpoint, resolvingAgainstBaseURL: false) else { return "" }
        origin.path = ""
        origin.port = nil
        origin.host = origin.host?.lowercased()
        return origin.url?.absoluteString ?? ""
    }

    init(endpoint: URL) {
        self.endpoint = endpoint
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 12
        configuration.timeoutIntervalForResource = 18
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        client = URLSession(configuration: configuration, delegate: RefuseRedirects(), delegateQueue: nil)
    }

    func challenge() async throws -> Nonce { try await send("POST", "/v1/auth/challenge") }

    func signIn(nonce: String, token: String, code: String) async throws -> Session {
        try await send("POST", "/v1/auth/apple", payload: SignIn(nonce: nonce, identityToken: token, authorizationCode: code))
    }

    func signInDevice(nonce: String, publicKey: String, signature: String, enrollment: String) async throws -> Session {
        try await send("POST", "/v1/auth/device", payload: DeviceProof(nonce: nonce,
            publicKey: publicKey, signature: signature, enrollment: enrollment))
    }

    func current(_ token: String) async throws -> PairResponse { try await send("GET", "/v1/pair", token: token) }

    func invite(_ token: String, key: String) async throws -> InvitationResponse {
        try await send("POST", "/v1/invites", token: token, payload: PublicKey(publicKey: key))
    }

    func accept(_ token: String, invitation: String, key: String) async throws -> PairResponse {
        try await send("POST", "/v1/invites/accept", token: token, payload: Accept(invitation: invitation, publicKey: key))
    }

    func decline(_ token: String, invitation: String) async throws -> StateResponse {
        try await send("POST", "/v1/invites/decline", token: token, payload: Decline(invitation: invitation))
    }

    func verify(_ token: String, pair: TogetherPair, fingerprint: String) async throws -> PairResponse {
        try await send("POST", path(pair, "verify"), token: token, payload: Verify(fingerprint: fingerprint, revision: pair.revision))
    }

    func consent(_ token: String, pair: TogetherPair, categories: [TogetherCategory]) async throws -> PairResponse {
        try await send("PUT", path(pair, "consent"), token: token, payload: Consent(categories: categories, revision: pair.revision))
    }

    func pull(_ token: String, pair: TogetherPair, revision: Int?, cursor: Int) async throws -> TogetherSyncPage {
        let query = revision.map { [URLQueryItem(name: "revision", value: String($0)), URLQueryItem(name: "after", value: String(cursor))] } ?? []
        return try await send("GET", path(pair, "sync"), token: token, query: query)
    }

    func push(_ token: String, pair: TogetherPair, upload: TogetherUpload) async throws -> Acknowledgment {
        try await send("POST", path(pair, "sync"), token: token, payload: upload)
    }

    func erase(_ token: String, pair: TogetherPair) async throws -> PairResponse {
        try await send("POST", path(pair, "erase"), token: token, payload: Revision(revision: pair.revision))
    }

    func disconnect(_ token: String, pair: TogetherPair) async throws -> StateResponse {
        try await send("DELETE", path(pair), token: token)
    }

    func signOut(_ token: String) async throws -> StateResponse { try await send("DELETE", "/v1/session", token: token) }

    private func path(_ pair: TogetherPair, _ action: String = "") -> String {
        "/v1/pairs/" + pair.id + (action.isEmpty ? "" : "/" + action)
    }

    private func send<Result: Decodable>(
        _ method: String, _ path: String, token: String? = nil, payload: (any Encodable)? = nil, query: [URLQueryItem] = []
    ) async throws -> Result {
        guard var parts = URLComponents(url: endpoint, resolvingAgainstBaseURL: false) else { throw URLError(.badURL) }
        parts.path = path
        parts.queryItems = query.isEmpty ? nil : query
        guard let url = parts.url else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.httpMethod = method
        if let token { request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization") }
        if let payload {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(payload)
        }
        let (bytes, result) = try await client.data(for: request)
        guard let response = result as? HTTPURLResponse, bytes.count <= 400_000 else { throw URLError(.badServerResponse) }
        let decoder = JSONDecoder()
        guard (200..<300).contains(response.statusCode) else {
            throw Failure(status: response.statusCode, code: (try? decoder.decode(ErrorResponse.self, from: bytes).error) ?? "unknown")
        }
        return try decoder.decode(Result.self, from: bytes)
    }

    private final class RefuseRedirects: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                        completionHandler: @escaping (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }
}
