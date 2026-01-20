// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ScreenshotK",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "ScreenshotK",
            path: "ScreenshotK"
        )
    ]
)
