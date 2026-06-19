//
//  BallDiffTests.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import XCTest
@testable import IGravityCore

final class BallDiffTests: XCTestCase {
    private func a(_ xs: [Int]) -> [AnyHashable] { xs.map { AnyHashable($0) } }

    func test_allNew_whenCurrentEmpty() {
        let d = diffTokens(current: a([]), incoming: a([1, 2, 3]))
        XCTAssertEqual(d, TokenDiff(added: a([1, 2, 3]), removed: a([]), kept: a([])))
    }

    func test_allRemoved_whenIncomingEmpty() {
        let d = diffTokens(current: a([1, 2]), incoming: a([]))
        XCTAssertEqual(d, TokenDiff(added: a([]), removed: a([1, 2]), kept: a([])))
    }

    func test_mixed_addRemoveKeep() {
        let d = diffTokens(current: a([1, 2, 3]), incoming: a([2, 3, 4]))
        XCTAssertEqual(d, TokenDiff(added: a([4]), removed: a([1]), kept: a([2, 3])))
    }

    func test_incomingDuplicate_takesFirstOnly() {
        let d = diffTokens(current: a([]), incoming: a([5, 5]))
        XCTAssertEqual(d, TokenDiff(added: a([5]), removed: a([]), kept: a([])))
    }
}
