//
//  BallDiff.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import Foundation

/// The token-level difference between the scene's current and incoming data.
public struct TokenDiff: Equatable {
    /// Tokens that appear only in the incoming collection, in incoming order.
    public let added: [AnyHashable]

    /// Tokens that appear only in the current collection, in current order.
    public let removed: [AnyHashable]

    /// Tokens present in both collections, in incoming order.
    public let kept: [AnyHashable]

    /// Creates a token difference from its added, removed, and retained groups.
    ///
    /// - Parameters:
    ///   - added: Tokens that must be added to the scene.
    ///   - removed: Tokens that must be removed from the scene.
    ///   - kept: Tokens whose existing scene nodes can be retained.
    public init(added: [AnyHashable], removed: [AnyHashable], kept: [AnyHashable]) {
        self.added = added; self.removed = removed; self.kept = kept
    }
}

/// Computes the token-level difference between the current and incoming collections.
///
/// Duplicate tokens in `incoming` are ignored after their first occurrence.
///
/// - Parameters:
///   - current: The tokens currently represented by the scene.
///   - incoming: The desired tokens in display order.
/// - Returns: The added, removed, and retained token groups.
public func diffTokens(current: [AnyHashable], incoming: [AnyHashable]) -> TokenDiff {
    let currentSet = Set(current)
    var seen = Set<AnyHashable>()
    var added: [AnyHashable] = []
    var kept: [AnyHashable] = []
    for t in incoming {
        guard seen.insert(t).inserted else { continue }   // 去重 incoming
        if currentSet.contains(t) { kept.append(t) } else { added.append(t) }
    }
    let incomingSet = seen
    let removed = current.filter { !incomingSet.contains($0) }
    return TokenDiff(added: added, removed: removed, kept: kept)
}
