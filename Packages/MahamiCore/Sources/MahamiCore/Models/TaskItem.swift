import Foundation

/// A single to-do entry.
///
/// Completion is stored as a timestamp, so "is it done" and "when was it done"
/// can never disagree.
public struct TaskItem: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var title: String
    public var notes: String
    public var priority: TaskPriority
    /// The day the task is due, normalized to the start of that day.
    public var dueDate: Date?
    public private(set) var completedAt: Date?
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        priority: TaskPriority = .medium,
        dueDate: Date? = nil,
        completedAt: Date? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.priority = priority
        self.dueDate = dueDate
        self.completedAt = completedAt
        self.createdAt = createdAt
    }

    public var isCompleted: Bool {
        completedAt != nil
    }

    /// Marks the task done or not done. Completing an already completed task
    /// keeps its original completion time.
    public mutating func setCompleted(_ completed: Bool, at now: Date) {
        if completed {
            completedAt = completedAt ?? now
        } else {
            completedAt = nil
        }
    }

    /// An unfinished task is overdue once its due day has fully passed.
    public func isOverdue(at now: Date, calendar: Calendar = .current) -> Bool {
        guard !isCompleted, let dueDate else { return false }
        return dueDate < calendar.startOfDay(for: now)
    }

    /// Whether an unfinished task is due on the same day as `now`.
    public func isDueToday(at now: Date, calendar: Calendar = .current) -> Bool {
        guard !isCompleted, let dueDate else { return false }
        return calendar.isDate(dueDate, inSameDayAs: now)
    }

    /// Case- and diacritic-insensitive match against the title and notes.
    /// An empty query matches every task.
    public func matches(_ query: String) -> Bool {
        guard !query.isEmpty else { return true }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        return title.range(of: query, options: options) != nil
            || notes.range(of: query, options: options) != nil
    }
}

extension TaskItem {
    /// The order tasks are shown in.
    ///
    /// Unfinished tasks come first: soonest due date, then highest priority,
    /// then newest. Finished tasks follow, most recently completed first.
    public static func displayOrder(_ lhs: TaskItem, _ rhs: TaskItem) -> Bool {
        switch (lhs.completedAt, rhs.completedAt) {
        case (nil, .some):
            return true
        case (.some, nil):
            return false
        case let (lhsDone?, rhsDone?):
            if lhsDone != rhsDone { return lhsDone > rhsDone }
            return lhs.id.uuidString < rhs.id.uuidString
        case (nil, nil):
            return activeOrder(lhs, rhs)
        }
    }

    private static func activeOrder(_ lhs: TaskItem, _ rhs: TaskItem) -> Bool {
        switch (lhs.dueDate, rhs.dueDate) {
        case let (lhsDue?, rhsDue?):
            if lhsDue != rhsDue { return lhsDue < rhsDue }
        case (.some, nil):
            return true
        case (nil, .some):
            return false
        case (nil, nil):
            break
        }
        if lhs.priority != rhs.priority { return lhs.priority > rhs.priority }
        if lhs.createdAt != rhs.createdAt { return lhs.createdAt > rhs.createdAt }
        return lhs.id.uuidString < rhs.id.uuidString
    }
}
