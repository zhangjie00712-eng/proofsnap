// swift-tools-version: 5.8
import PackageDescription

let package = Package(
    name: "ProofSnap",
    platforms: [
        .macOS(.v13),
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "ProofKit",
            targets: ["ProofKit"]
        )
    ],
    targets: [
        .target(
            name: "ProofKit",
            path: "Sources/ProofKit"
        ),
        .testTarget(
            name: "ProofKitTests",
            dependencies: ["ProofKit"],
            path: "Tests/ProofKitTests"
        )
    ]
)
