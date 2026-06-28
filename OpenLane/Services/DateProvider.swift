//
//  DateProvider.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-28.
//

import Foundation

/// A thread-safe, mockable clock provider to resolve temporal coupling.
public protocol DateProviding: Sendable {
    var now: Date { get }
}

/// Production implementation returning the actual system time.
public struct SystemDateProvider: DateProviding {
    public var now: Date { Date() }
    
    public init() {}
}
