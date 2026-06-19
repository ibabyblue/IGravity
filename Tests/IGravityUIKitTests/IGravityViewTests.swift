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
}
