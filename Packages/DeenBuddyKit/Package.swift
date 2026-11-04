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
        .target(name: "DeenBuddyKit"),
        .testTarget(
            name: "DeenBuddyKitTests",
            dependencies: ["DeenBuddyKit"]
        ),
    ]
)
