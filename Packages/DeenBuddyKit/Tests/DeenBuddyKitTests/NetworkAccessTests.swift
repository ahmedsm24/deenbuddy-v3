import Foundation
import XCTest

/// Only the reviewed transport and user-initiated publisher links may use the network.
final class NetworkAccessTests: XCTestCase {
    private let forbidden = [
        "URLSession", "URLRequest", "NWConnection", "NWListener", "NWBrowser",
        "import Network", "import CloudKit", "import MultipeerConnectivity",
        "WKWebView", "SFSafariViewController", "http://", "https://",
    ]

    func testNetworkingIsLimitedToTogetherTransportAndPublisherLinks() throws {
        let sources = RepositoryPaths.swiftFiles(under: RepositoryPaths.appSources)
            + RepositoryPaths.swiftFiles(under: RepositoryPaths.packageSources)
        XCTAssertFalse(sources.isEmpty)

        var findings: [String] = []
        for url in sources {
            var text = try String(contentsOf: url, encoding: .utf8)
            let publisherLinks: [String: [String]] = [
                "QuranLibraryView.swift": [
                    "https://tanzil.net/",
                    "https://surahquran.com/quran-mp3-qari-en-15.html",
                ],
                "DuasView.swift": ["https://tanzil.net/"],
                "ReminderSettingsView.swift": [
                    "https://commons.wikimedia.org/wiki/File:Adhan,_Great_Mosque_of_Mecca_-_Jan_21,_2013.webm",
                ],
            ]
            for link in publisherLinks[url.lastPathComponent] ?? [] {
                text = text.replacingOccurrences(of: #"URL(string: "\#(link)")"#, with: "")
            }
            let allowed = url.lastPathComponent == "TogetherHTTP.swift" ? ["URLSession", "URLRequest"] : []
            for token in forbidden where !allowed.contains(token) && text.contains(token) {
                findings.append("\(url.lastPathComponent): \(token)")
            }
        }
        XCTAssertEqual(findings, [])
    }
}
