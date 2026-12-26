// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RedKit",
    defaultLocalization: "es",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "RedKit", targets: ["RedKit"]),
    ],
    targets: [
        .target(name: "RedKit"),
        .testTarget(
            name: "RedKitTests",
            dependencies: ["RedKit"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
