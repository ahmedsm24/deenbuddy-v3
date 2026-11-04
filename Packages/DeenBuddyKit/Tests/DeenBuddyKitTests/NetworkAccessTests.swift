import Foundation
import XCTest

/// Checkpoint 1 has no partner sync, accounts, or remote content, and Settings
/// tells the user that Deen Buddy sends nothing over the internet. This scan
/// keeps networking APIs out of the app and package sources until a reviewed
/// checkpoint introduces them deliberately.
final class NetworkAccessTests: XCTestCase {
    private let forbidden = [
        "URLSession", "URLRequest", "NWConnection", "NWListener", "NWBrowser",
        "import Network", "import CloudKit", "import MultipeerConnectivity",
        "WKWebView", "SFSafariViewController", "http://", "https://",
    ]

    func testSourcesUseNoNetworkingAPIs() throws {
        let sources = RepositoryPaths.swiftFiles(under: RepositoryPaths.appSources)
            + RepositoryPaths.swiftFiles(under: RepositoryPaths.packageSources)
        XCTAssertFalse(sources.isEmpty)

        var findings: [String] = []
        for url in sources {
            let text = try String(contentsOf: url, encoding: .utf8)
            for token in forbidden where text.contains(token) {
                findings.append("\(url.lastPathComponent): \(token)")
            }
        }
        XCTAssertEqual(findings, [])
    }
}
