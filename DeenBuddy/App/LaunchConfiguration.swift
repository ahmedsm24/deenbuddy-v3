import DeenBuddyKit
import Foundation

struct LaunchConfiguration {
    let dataRoot: URL

    static func current() throws -> LaunchConfiguration {
        #if DEBUG
        // UI tests pass `-DeenBuddyStorageNamespace <name>` to get an isolated,
        // relaunch-stable data root. Release builds ignore it.
        if let namespace = UserDefaults.standard.string(forKey: "DeenBuddyStorageNamespace"), isSafeNamespace(namespace) {
            let root = FileManager.default.temporaryDirectory
                .appendingPathComponent("DeenBuddyUITests", isDirectory: true)
                .appendingPathComponent(namespace, isDirectory: true)
            return LaunchConfiguration(dataRoot: root)
        }
        #endif

        return LaunchConfiguration(dataRoot: try LocalDataStack.defaultRootDirectory())
    }

    private static func isSafeNamespace(_ namespace: String) -> Bool {
        !namespace.isEmpty && namespace.count <= 80 && namespace.unicodeScalars.allSatisfy { scalar in
            scalar.isASCII && (CharacterSet.alphanumerics.contains(scalar) || scalar == "-")
        }
    }
}
