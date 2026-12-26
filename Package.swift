// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "WolfSuite",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "WolfSuite", targets: ["WolfSuite"])
    ],
    targets: [
        .executableTarget(
            name: "WolfSuite",
            path: "Sources/WolfSuite",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("IOKit")
            ]
        )
    ]
)
