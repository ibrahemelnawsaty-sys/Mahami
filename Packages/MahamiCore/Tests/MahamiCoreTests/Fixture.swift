import Foundation
import MahamiCore

/// Fixed time, calendar and task builders so tests never depend on the clock
/// or the time zone of the machine running them.
enum Fixture {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    /// 2026-12-13 12:00:00 UTC.
    static let now = Date(timeIntervalSince1970: 1_797_163_200)

    /// The start of the day `offset` days from `now`.
    static func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
    }

    static func task(
        _ title: String,
        notes: String = "",
        priority: TaskPriority = .medium,
        dueInDays: Int? = nil,
        completedAt: Date? = nil,
        createdAt: Date = now
    ) -> TaskItem {
        TaskItem(
            title: title,
            notes: notes,
            priority: priority,
            dueDate: dueInDays.map { day($0) },
            completedAt: completedAt,
            createdAt: createdAt
        )
    }

    static func draft(_ title: String, priority: TaskPriority = .medium) -> TaskDraft {
        var draft = TaskDraft(defaultDueDate: now)
        draft.title = title
        draft.priority = priority
        return draft
    }
}

/// A clock the test can move, safe to read from the view model's `@Sendable` closure.
final class MutableClock: @unchecked Sendable {
    private let lock = NSLock()
    private var current: Date

    init(_ date: Date) {
        current = date
    }

    var date: Date {
        get { lock.withLock { current } }
        set { lock.withLock { current = newValue } }
    }
}

/// A store whose file cannot be read, and which counts how often it is written.
actor UnreadableTaskStore: TaskStore {
    struct Failure: Error {}

    private(set) var saveCount = 0

    func load() throws -> [TaskItem] {
        throw Failure()
    }

    func save(_ tasks: [TaskItem]) {
        saveCount += 1
    }
}

/// A store that fails on demand, for exercising error handling.
struct FailingTaskStore: TaskStore {
    struct Failure: Error {}

    var failsOnLoad = false
    /// Fails the way `FileTaskStore` does after setting an unreadable file aside.
    var reportsCorruptionOnLoad = false
    var failsOnSave = false

    func load() async throws -> [TaskItem] {
        if reportsCorruptionOnLoad { throw TaskStoreError.corruptedData }
        if failsOnLoad { throw Failure() }
        return []
    }

    func save(_ tasks: [TaskItem]) async throws {
        if failsOnSave { throw Failure() }
    }
}
