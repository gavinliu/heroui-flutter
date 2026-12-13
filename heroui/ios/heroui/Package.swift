// swift-tools-version: 5.9

import Foundation
import PackageDescription

// Older Flutter versions provide Flutter.framework through Xcode settings.
let frameworkManifest = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .appendingPathComponent("../FlutterFramework/Package.swift")
let usesFlutterPackage = FileManager.default.fileExists(atPath: frameworkManifest.path)

let package = Package(
    name: "heroui",
    platforms: [.iOS(.v13)],
    products: [.library(name: "heroui", targets: ["heroui"])],
    dependencies: usesFlutterPackage ? [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
    ] : [],
    targets: [
        .target(name: "heroui", dependencies: usesFlutterPackage ? [
            .product(name: "FlutterFramework", package: "FlutterFramework"),
        ] : []),
    ]
)
