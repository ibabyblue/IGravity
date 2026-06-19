//
//  BallDiff.swift
//  IGravity
//
//  Created by ibabyblue on 2026/06/19.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import Foundation

/// 一次数据更新的 token 差异分组。
public struct TokenDiff: Equatable {
    public let added: [AnyHashable]
    public let removed: [AnyHashable]
    public let kept: [AnyHashable]

    public init(added: [AnyHashable], removed: [AnyHashable], kept: [AnyHashable]) {
        self.added = added; self.removed = removed; self.kept = kept
    }
}

/// 按 token 比对新旧集合，产出新增/删除/保留。incoming 内重复 token 只取首次出现。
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
