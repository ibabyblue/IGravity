// swift-tools-version: 6.2
//
//  Package.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import PackageDescription

let package = Package(
    name: "IGravity",
    platforms: [.iOS(.v16)],
    products: [
        .library(name: "IGravity-Core", targets: ["IGravityCore"]),
        .library(name: "IGravity-SwiftUI", targets: ["IGravitySwiftUI"]),
        .library(name: "IGravity-UIKit", targets: ["IGravityUIKit"]),
    ],
    targets: [
        .target(name: "IGravityCore"),
        .target(name: "IGravitySwiftUI", dependencies: ["IGravityCore"]),
        .target(name: "IGravityUIKit", dependencies: ["IGravityCore"]),
        .testTarget(name: "IGravityCoreTests", dependencies: ["IGravityCore"]),
        .testTarget(name: "IGravityUIKitTests", dependencies: ["IGravityUIKit"]),
        .testTarget(name: "IGravitySwiftUITests", dependencies: ["IGravitySwiftUI"]),
    ]
)
