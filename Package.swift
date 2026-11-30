// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Stillpoint",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "Stillpoint", targets: ["Stillpoint"]),
        .library(name: "StillpointCore", targets: ["StillpointCore"]),
    ],
    targets: [
        .target(
            name: "StillpointCore",
            path: "Sources/StillpointCore",
            swiftSettings: [.swiftLanguageMode(.v5)],
            linkerSettings: [
                .linkedFramework("Security"),
                .linkedFramework("CryptoKit"),
                .linkedFramework("PDFKit"),
                .linkedFramework("NaturalLanguage"),
                .linkedFramework("Accelerate"),
                .linkedFramework("FoundationModels"),
            ]
        ),
        .executableTarget(
            name: "Stillpoint",
            dependencies: ["StillpointCore"],
            path: "Sources/Stillpoint",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "StillpointCoreTests",
            dependencies: ["StillpointCore"],
            path: "Tests/StillpointCoreTests",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
