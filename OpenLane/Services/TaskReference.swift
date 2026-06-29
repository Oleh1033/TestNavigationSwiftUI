//
//  TaskReference.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-28.
//

import Foundation

/// A thread-safe wrapper to hold and cancel a Task.
/// Safe to read and write from any concurrency context.
final class TaskReference: @unchecked Sendable {
    private let lock = NSLock()
    private var task: Task<Void, Never>?
    
    init() {}
    
    func set(_ task: Task<Void, Never>) {
        lock.lock()
        defer { lock.unlock() }
        self.task = task
    }
    
    func cancel() {
        lock.lock()
        defer { lock.unlock() }
        task?.cancel()
        task = nil
    }
}
