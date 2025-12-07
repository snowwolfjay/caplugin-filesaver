// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Filesaver",
    platforms: [.iOS(.v14)],
    products: [
        .library(
            name: "Filesaver",
            targets: ["FileSaverPlugin"])
    ],
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor-swift-pm.git", from: "7.0.0")
    ],
    targets: [
        .target(
            name: "FileSaverPlugin",
            dependencies: [
                .product(name: "Capacitor", package: "capacitor-swift-pm"),
                .product(name: "Cordova", package: "capacitor-swift-pm")
            ],
            path: "ios/Sources/FileSaverPlugin"),
        .testTarget(
            name: "FileSaverPluginTests",
            dependencies: ["FileSaverPlugin"],
            path: "ios/Tests/FileSaverPluginTests")
    ]
)