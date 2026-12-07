// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ScribeHUD",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "ScribeHUD", targets: ["ScribeHUD"])
    ],
    targets: [
        .executableTarget(
            name: "ScribeHUD",
            path: "Sources/ScribeHUD",
            exclude: ["App/Info.plist"],
            resources: [.process("Resources")],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("Carbon"),
                .linkedFramework("ScreenCaptureKit"),
                .linkedFramework("Vision"),
                .linkedFramework("SwiftUI")
            ]
        ),
        .testTarget(
            name: "ScribeHUDTests",
            dependencies: ["ScribeHUD"],
            path: "Tests/ScribeHUDTests"
        )
    ]
)
