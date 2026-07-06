//
//  IGravityViewTests.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import XCTest
import UIKit
@testable import IGravityUIKit

@MainActor
final class IGravityViewTests: XCTestCase {

    private func cell(color: UIColor = .red, side: CGFloat = 40) -> UIView {
        let v = UIView(frame: CGRect(x: 0, y: 0, width: side, height: side))
        v.backgroundColor = color
        return v
    }

    func test_snapshot_nonNilWithCorrectPixelSize() {
        let cg = BallSnapshot.cgImage(from: cell(side: 30))
        XCTAssertNotNil(cg)
        // UIGraphicsImageRenderer 用屏幕 scale；像素 = pt * scale，故 >= pt。
        XCTAssertEqual(cg!.width, Int(30 * UIScreen.main.scale))
    }

    func test_snapshot_zeroSizeReturnsNil() {
        let v = UIView(frame: .zero)   // 无尺寸、无 intrinsic
        XCTAssertNil(BallSnapshot.cgImage(from: v))
    }

    func test_setItems_buildsBallPerItem() {
        let view = IGravityView<Int>()
        view.frame = CGRect(x: 0, y: 0, width: 200, height: 200)
        view.setItems([1, 2, 3]) { _ in self.cell() }
        XCTAssertEqual(view.sceneForTesting.ballCount, 3)
    }

    func test_select_firesOnSelectWithItem() {
        let view = IGravityView<Int>()
        view.frame = CGRect(x: 0, y: 0, width: 200, height: 200)
        view.layoutIfNeeded()   // 触发 presentScene
        var picked: Int?
        view.onSelect = { picked = $0 }
        view.setItems([42]) { _ in self.cell() }
        let node = view.sceneForTesting.ballNode(for: AnyHashable(42))!
        node.position = CGPoint(x: 100, y: 100)
        // 直接驱动 scene 命中（绕过 SKView 坐标换算的视图层依赖）
        view.sceneForTesting.handleTap(atScenePoint: CGPoint(x: 100, y: 100))
        XCTAssertEqual(picked, 42)
    }

    func test_setImageItems_updatesOnlyLoadedBallTexture() {
        let loader = MockImageLoader()
        let view = IGravityView<Int>(imageLoader: loader)
        view.frame = CGRect(x: 0, y: 0, width: 200, height: 200)
        let url1 = URL(string: "https://example.com/1.png")!
        let url2 = URL(string: "https://example.com/2.png")!

        view.setImageItems([1, 2], imageURL: { $0 == 1 ? url1 : url2 }, diameter: 56)
        let node1 = view.sceneForTesting.ballNode(for: AnyHashable(1))!
        let node2 = view.sceneForTesting.ballNode(for: AnyHashable(2))!
        let originalTexture2 = node2.fillTexture

        loader.complete(url1, image: makeImage(.red))

        XCTAssertTrue(view.sceneForTesting.ballNode(for: AnyHashable(1)) === node1)
        XCTAssertTrue(view.sceneForTesting.ballNode(for: AnyHashable(2)) === node2)
        XCTAssertEqual(node1.diameter, 56, accuracy: 1e-6)
        XCTAssertTrue(node2.fillTexture === originalTexture2)
    }

    func test_setImageItems_ignoresStaleLoadAfterURLChanges() {
        let loader = MockImageLoader()
        let view = IGravityView<Int>(imageLoader: loader)
        let oldURL = URL(string: "https://example.com/old.png")!
        let newURL = URL(string: "https://example.com/new.png")!

        view.setImageItems([1], imageURL: { _ in oldURL }, diameter: 56)
        view.setImageItems([1], imageURL: { _ in newURL }, diameter: 56)
        let node = view.sceneForTesting.ballNode(for: AnyHashable(1))!
        let placeholderTexture = node.fillTexture

        loader.complete(oldURL, image: makeImage(.red))
        XCTAssertTrue(node.fillTexture === placeholderTexture)

        loader.complete(newURL, image: makeImage(.green))
        XCTAssertFalse(node.fillTexture === placeholderTexture)
    }

    func test_deinitCancelsPendingImageLoads() {
        let loader = MockImageLoader()
        let url = URL(string: "https://example.com/1.png")!
        var operation: MockImageLoadOperation?

        do {
            let view = IGravityView<Int>(imageLoader: loader)
            view.setImageItems([1], imageURL: { _ in url }, diameter: 56)
            operation = loader.operation(for: url)
            XCTAssertFalse(operation?.isCancelled ?? true)
        }

        XCTAssertTrue(operation?.isCancelled ?? false)
    }

    private func makeImage(_ color: UIColor) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 12, height: 12))
        return renderer.image { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 12, height: 12))
        }
    }
}

private final class MockImageLoadOperation: IGravityImageLoadOperation {
    private(set) var isCancelled = false
    func cancel() { isCancelled = true }
}

private final class MockImageLoader: IGravityImageLoading {
    private var completions: [URL: [(UIImage?) -> Void]] = [:]
    private var operations: [URL: MockImageLoadOperation] = [:]

    func loadImage(with url: URL, completion: @escaping (UIImage?) -> Void) -> IGravityImageLoadOperation? {
        completions[url, default: []].append(completion)
        let operation = MockImageLoadOperation()
        operations[url] = operation
        return operation
    }

    func complete(_ url: URL, image: UIImage?) {
        let callbacks = completions.removeValue(forKey: url) ?? []
        callbacks.forEach { $0(image) }
    }

    func operation(for url: URL) -> MockImageLoadOperation? {
        operations[url]
    }
}
