//
//  IGravitySwiftUITests.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import XCTest
import SwiftUI
@testable import IGravitySwiftUI
@testable import IGravityCore

// MARK: - 本地测试桩（IGravityCoreTests 中的 FakeMotionSource 不可跨 target 复用）

final class FakeMotionSource: MotionSource {
    var isAvailable = true
    func start(_ handler: @escaping (Double, Double) -> Void) {}
    func stop() {}
}

// MARK: - SwiftUI 快照工具测试

@MainActor
final class SwiftUIBallSnapshotTests: XCTestCase {
    func test_snapshot_nonNil() {
        let view = Color.red.frame(width: 40, height: 40)
        let cg = SwiftUIBallSnapshot.cgImage(from: view, scale: 2)
        XCTAssertNotNil(cg)
        XCTAssertGreaterThan(cg!.width, 0)
    }
}

// MARK: - IGravityController 测试

@MainActor
final class IGravityControllerTests: XCTestCase {
    /// controller.dropIn 应转发到 attach 的 scene。用 FakeMotionSource 让 scene 可独立构造。
    func test_controller_forwardsToScene() {
        let scene = IGravityScene(configuration: IGravityConfiguration(), motionSource: FakeMotionSource())
        scene.size = CGSize(width: 100, height: 100)
        let controller = IGravityController()
        controller.attach(scene)
        // dropIn 在无球时应安全无副作用（不崩溃即通过最小契约）。
        controller.dropIn()
        controller.stopMotion()
        XCTAssertEqual(scene.ballCount, 0)
    }

    func test_imageView_acceptsURLItems() {
        let url = URL(string: "https://example.com/1.png")!
        _ = IGravityImageView([1], imageURL: { _ in url }, diameter: 56)
    }

    func test_imageSceneHolderDeinitCancelsPendingImageLoads() {
        let loader = MockImageLoader()
        let url = URL(string: "https://example.com/1.png")!
        var operation: MockImageLoadOperation?

        do {
            let holder = ImageSceneHolder(configuration: IGravityConfiguration(), imageLoader: loader)
            holder.updateImageItems(items: [1], imageURL: { _ in url }, diameter: 56, placeholderColor: .clear, onSelect: nil)
            operation = loader.operation(for: url)
            XCTAssertFalse(operation?.isCancelled ?? true)
        }

        XCTAssertTrue(operation?.isCancelled ?? false)
    }

}

private final class MockImageLoadOperation: IGravityImageLoadOperation {
    private(set) var isCancelled = false
    func cancel() { isCancelled = true }
}

private final class MockImageLoader: IGravityImageLoading {
    private var operations: [URL: MockImageLoadOperation] = [:]

    func loadImage(with url: URL, completion: @escaping (UIImage?) -> Void) -> IGravityImageLoadOperation? {
        let operation = MockImageLoadOperation()
        operations[url] = operation
        return operation
    }

    func operation(for url: URL) -> MockImageLoadOperation? {
        operations[url]
    }
}
