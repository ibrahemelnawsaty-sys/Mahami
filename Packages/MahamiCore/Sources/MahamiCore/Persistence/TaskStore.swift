import Foundation

/// Where tasks are loaded from and saved to.
public protocol TaskStore: Sendable {
    /// Returns every stored task, or an empty list if nothing was saved yet.
    func load() async throws -> [TaskItem]

    /// Replaces the stored tasks with `tasks`.
    func save(_ tasks: [TaskItem]) async throws
}

public enum TaskStoreError: Error, Equatable, Sendable {
    /// The stored data exists but could not be decoded.
    case corruptedData
}

/// Keeps tasks in memory only. Used by tests and anywhere a throwaway store
/// is enough.
public actor InMemoryTaskStore: TaskStore {
    private var tasks: [TaskItem]
    public private(set) var saveCount = 0

    public init(tasks: [TaskItem] = []) {
        self.tasks = tasks
    }

    public func load() -> [TaskItem] {
        tasks
    }

    public func save(_ tasks: [TaskItem]) {
        self.tasks = tasks
        saveCount += 1
    }
}
