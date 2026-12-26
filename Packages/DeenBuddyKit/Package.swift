// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DeenBuddyKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "DeenBuddyKit", targets: ["DeenBuddyKit"]),
    ],
    targets: [
        .target(name: "Adhan", path: "Vendor/Adhan", exclude: ["LICENSE", "METHODS.md", "UPSTREAM.md"], sources: ["Sources"]),
        // Keep the bundled SQLite symbols private to coexist with system SQLite.
        .target(name: "CompanionIndex", cSettings: [
            .define("SQLITE_API", to: "__attribute__((visibility(\"hidden\")))"),
            .define("SQLITE_ENABLE_FTS5"),
            .define("SQLITE_OMIT_LOAD_EXTENSION"),
            .define("SQLITE_THREADSAFE", to: "2"),
        ], linkerSettings: [.linkedLibrary("m", .when(platforms: [.linux]))]),
        .target(name: "DeenBuddyKit", dependencies: ["Adhan", "CompanionIndex"], resources: [
            .copy("Resources/Quran"),
            .copy("Resources/Companion"),
        ]),
        .testTarget(
            name: "DeenBuddyKitTests",
            dependencies: ["DeenBuddyKit"]
        ),
    ]
)
