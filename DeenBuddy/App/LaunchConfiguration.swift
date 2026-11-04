import DeenBuddyKit
import Foundation
import os

struct LaunchConfiguration {
    let dataRoot: URL

    private static let logger = Logger(subsystem: "com.ahmedabdulnaoman.deenbuddy", category: "storage")

    static func current() -> LaunchConfiguration {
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

        do {
            return LaunchConfiguration(dataRoot: try LocalDataStack.defaultRootDirectory())
        } catch {
            // The app must stay usable (section 3.1); changes may not survive relaunch.
            logger.error("Application Support unavailable; using temporary storage")
            return LaunchConfiguration(
                dataRoot: FileManager.default.temporaryDirectory.appendingPathComponent("DeenBuddy", isDirectory: true)
            )
        }
    }

    private static func isSafeNamespace(_ namespace: String) -> Bool {
        !namespace.isEmpty && namespace.count <= 80 && namespace.unicodeScalars.allSatisfy { scalar in
            scalar.isASCII && (CharacterSet.alphanumerics.contains(scalar) || scalar == "-")
        }
    }
}
