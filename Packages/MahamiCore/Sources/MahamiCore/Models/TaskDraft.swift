import Foundation

/// The editable form state behind the "new task" and "edit task" screens.
public struct TaskDraft: Equatable, Sendable {
    public var title: String
    public var notes: String
    public var priority: TaskPriority
    public var hasDueDate: Bool
    /// Only meaningful while `hasDueDate` is true.
    public var dueDate: Date

    /// A blank draft for a new task. `defaultDueDate` is what the date picker
    /// starts on if the user turns the due date on.
    public init(defaultDueDate: Date = Date()) {
        self.title = ""
        self.notes = ""
        self.priority = .medium
        self.hasDueDate = false
        self.dueDate = defaultDueDate
    }

    /// A draft pre-filled from an existing task.
    public init(task: TaskItem, defaultDueDate: Date = Date()) {
        self.title = task.title
        self.notes = task.notes
        self.priority = task.priority
        self.hasDueDate = task.dueDate != nil
        self.dueDate = task.dueDate ?? defaultDueDate
    }

    public var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public var trimmedNotes: String {
        notes.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// A task needs a non-blank title; everything else is optional.
    public var isValid: Bool {
        !trimmedTitle.isEmpty
    }

    public func makeTask(now: Date, calendar: Calendar = .current) -> TaskItem {
        TaskItem(
            title: trimmedTitle,
            notes: trimmedNotes,
            priority: priority,
            dueDate: normalizedDueDate(calendar: calendar),
            createdAt: now
        )
    }

    /// Copies the edited fields onto `task`, leaving its identity, creation
    /// time and completion state untouched.
    public func apply(to task: inout TaskItem, calendar: Calendar = .current) {
        task.title = trimmedTitle
        task.notes = trimmedNotes
        task.priority = priority
        task.dueDate = normalizedDueDate(calendar: calendar)
    }

    private func normalizedDueDate(calendar: Calendar) -> Date? {
        hasDueDate ? calendar.startOfDay(for: dueDate) : nil
    }
}
