import Foundation

/// Which tasks the list shows.
public enum TaskFilter: String, CaseIterable, Sendable {
    case all
    case active
    case completed

    public func includes(_ task: TaskItem) -> Bool {
        switch self {
        case .all:
            return true
        case .active:
            return !task.isCompleted
        case .completed:
            return task.isCompleted
        }
    }
}
