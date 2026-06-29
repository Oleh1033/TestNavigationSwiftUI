//
//  TaskReference.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-28.
//

import Foundation

/// A thread-safe wrapper to hold and cancel a Task.
/// Safe to read and write from any concurrency context.
public final class TaskReference: @unchecked Sendable {
    private let lock = NSLock()
    private var task: Task<Void, Never>?
    
    public init() {}
    
    public func set(_ task: Task<Void, Never>) {
        lock.lock()
        defer { lock.unlock() }
        self.task = task
    }
    
    public func cancel() {
        lock.lock()
        defer { lock.unlock() }
        task?.cancel()
        task = nil
    }
}
