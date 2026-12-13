import Foundation
import Observation

/// Owns the task list: loading, editing, filtering and saving.
///
/// Edits change `tasks` immediately so the UI never waits on disk. Each edit
/// queues a save of the resulting list, and saves run one after another in
/// the order the edits were made.
@MainActor
@Observable
public final class TaskListViewModel {
    public enum LoadState: Equatable, Sendable {
        case idle
        case loading
        case loaded
        case failed
    }

    public enum PersistenceFailure: Equatable, Sendable {
        /// The saved tasks could not be read. The file was left untouched, so
        /// editing stays off until a later load succeeds.
        case load
        /// The saved file was unreadable and has been set aside. The list
        /// starts empty and editing is allowed.
        case corrupted
        case save
    }

    public private(set) var tasks: [TaskItem] = []
    public private(set) var loadState: LoadState = .idle
    /// The moment the screens treat as "now" when judging what is overdue or
    /// due today. It moves only when `refreshReferenceDate()` runs, which is
    /// what makes views that read it redraw after midnight.
    public private(set) var referenceDate: Date
    public var filter: TaskFilter = .all
    public var searchText: String = ""
    /// Set when loading or saving fails. The UI reports it once, then clears it.
    public var persistenceFailure: PersistenceFailure? = nil

    private let store: any TaskStore
    private let now: @Sendable () -> Date
    private let calendar: Calendar
    @ObservationIgnored private var pendingSave: Task<Void, Never>?

    public init(
        store: any TaskStore,
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.store = store
        self.calendar = calendar
        self.now = now
        self.referenceDate = now()
    }

    // MARK: - Reading

    /// True once the first load has finished, whether or not it succeeded.
    public var isReady: Bool {
        loadState == .loaded || loadState == .failed
    }

    /// Whether tasks can be changed. Edits are refused until the saved tasks
    /// have loaded, so a list that failed to load can never overwrite them.
    public var canEdit: Bool {
        loadState == .loaded
    }

    /// The tasks matching the current filter and search text, in display order.
    public var visibleTasks: [TaskItem] {
        let activeFilter = filter
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return tasks
            .filter { activeFilter.includes($0) && $0.matches(query) }
            .sorted(by: TaskItem.displayOrder)
    }

    public var statistics: TaskStatistics {
        TaskStatistics(tasks: tasks, now: referenceDate, calendar: calendar)
    }

    public func isOverdue(_ task: TaskItem) -> Bool {
        task.isOverdue(at: referenceDate, calendar: calendar)
    }

    /// Moves the reference date to the current time. Call it when the app
    /// returns to the foreground and when the calendar day changes.
    public func refreshReferenceDate() {
        referenceDate = now()
    }

    /// A blank draft whose date picker starts on today.
    public func makeDraft() -> TaskDraft {
        TaskDraft(defaultDueDate: now())
    }

    /// A draft pre-filled from `task`.
    public func makeDraft(editing task: TaskItem) -> TaskDraft {
        TaskDraft(task: task, defaultDueDate: now())
    }

    // MARK: - Loading

    public func load() async {
        guard loadState == .idle || loadState == .failed else { return }
        loadState = .loading
        do {
            tasks = try await store.load()
            loadState = .loaded
        } catch TaskStoreError.corruptedData {
            // The store has already set the unreadable file aside, so starting
            // with an empty list cannot overwrite anything recoverable.
            tasks = []
            loadState = .loaded
            persistenceFailure = .corrupted
        } catch {
            // The file may be fine (a read error, a locked file). Leave it
            // alone and refuse edits until a later load succeeds.
            loadState = .failed
            persistenceFailure = .load
        }
        refreshReferenceDate()
    }

    // MARK: - Editing

    /// Adds a task from `draft`. Returns false, changing nothing, if the draft
    /// is not valid.
    @discardableResult
    public func add(_ draft: TaskDraft) -> Bool {
        guard canEdit, draft.isValid else { return false }
        tasks.append(draft.makeTask(now: now(), calendar: calendar))
        persist()
        return true
    }

    /// Applies `draft` to the task with the given id. Returns false, changing
    /// nothing, if the draft is not valid or the task no longer exists.
    @discardableResult
    public func update(_ id: TaskItem.ID, with draft: TaskDraft) -> Bool {
        guard canEdit, draft.isValid, let index = tasks.firstIndex(where: { $0.id == id }) else {
            return false
        }
        var task = tasks[index]
        draft.apply(to: &task, calendar: calendar)
        tasks[index] = task
        persist()
        return true
    }

    public func toggleCompletion(of id: TaskItem.ID) {
        guard canEdit, let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        var task = tasks[index]
        task.setCompleted(!task.isCompleted, at: now())
        tasks[index] = task
        persist()
    }

    public func delete(_ id: TaskItem.ID) {
        guard canEdit, let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks.remove(at: index)
        persist()
    }

    public func clearCompleted() {
        guard canEdit, tasks.contains(where: \.isCompleted) else { return }
        tasks.removeAll(where: \.isCompleted)
        persist()
    }

    public func deleteAll() {
        guard canEdit, !tasks.isEmpty else { return }
        tasks.removeAll()
        persist()
    }

    // MARK: - Saving

    /// Suspends until every save queued so far has finished.
    public func waitForPendingSave() async {
        await pendingSave?.value
    }

    private func persist() {
        let snapshot = tasks
        let previous = pendingSave
        pendingSave = Task { [weak self, store] in
            await previous?.value
            do {
                try await store.save(snapshot)
            } catch {
                self?.persistenceFailure = .save
            }
        }
    }
}
