// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Parasocial",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "ParasocialCore",
            targets: ["ParasocialCore"]
        )
    ],
    targets: [
        .target(
            name: "ParasocialCore",
            path: "Sources/ParasocialCore"
        ),
        .testTarget(
            name: "ParasocialCoreTests",
            dependencies: ["ParasocialCore"],
            path: "Tests/ParasocialCoreTests"
        )
    ]
)
