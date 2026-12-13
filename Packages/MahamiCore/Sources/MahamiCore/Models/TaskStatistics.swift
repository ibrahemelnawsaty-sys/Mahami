import Foundation

/// Counts derived from a list of tasks at a given moment.
public struct TaskStatistics: Equatable, Sendable {
    public let total: Int
    public let completed: Int
    public let overdue: Int
    public let dueToday: Int
    /// Unfinished tasks per priority. Priorities with no tasks are absent.
    public let activeByPriority: [TaskPriority: Int]

    public init(tasks: [TaskItem], now: Date, calendar: Calendar = .current) {
        var completed = 0
        var overdue = 0
        var dueToday = 0
        var activeByPriority: [TaskPriority: Int] = [:]

        for task in tasks {
            if task.isCompleted {
                completed += 1
                continue
            }
            activeByPriority[task.priority, default: 0] += 1
            if task.isOverdue(at: now, calendar: calendar) {
                overdue += 1
            } else if task.isDueToday(at: now, calendar: calendar) {
                dueToday += 1
            }
        }

        self.total = tasks.count
        self.completed = completed
        self.overdue = overdue
        self.dueToday = dueToday
        self.activeByPriority = activeByPriority
    }

    public var active: Int {
        total - completed
    }

    /// Share of tasks that are done, from 0 to 1. Zero when there are no tasks.
    public var completionRate: Double {
        total == 0 ? 0 : Double(completed) / Double(total)
    }

    public func activeCount(for priority: TaskPriority) -> Int {
        activeByPriority[priority, default: 0]
    }
}
