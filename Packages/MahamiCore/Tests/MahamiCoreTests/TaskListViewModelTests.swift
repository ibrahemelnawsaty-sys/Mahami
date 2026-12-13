import Foundation
import MahamiCore
import Testing

@MainActor
@Suite("TaskListViewModel")
struct TaskListViewModelTests {
    private func makeViewModel(store: any TaskStore) -> TaskListViewModel {
        TaskListViewModel(store: store, calendar: Fixture.calendar, now: { Fixture.now })
    }

    // MARK: - Loading

    @Test("Loading shows the stored tasks and marks the list ready")
    func load() async {
        let stored = [Fixture.task("One"), Fixture.task("Two")]
        let viewModel = makeViewModel(store: InMemoryTaskStore(tasks: stored))
        #expect(viewModel.loadState == .idle)
        #expect(!viewModel.isReady)

        await viewModel.load()

        #expect(viewModel.tasks == stored)
        #expect(viewModel.loadState == .loaded)
        #expect(viewModel.isReady)
        #expect(viewModel.persistenceFailure == nil)
    }

    @Test("A failed load is reported and can be retried")
    func loadFailure() async {
        let viewModel = makeViewModel(store: FailingTaskStore(failsOnLoad: true))

        await viewModel.load()

        #expect(viewModel.loadState == .failed)
        #expect(viewModel.persistenceFailure == .load)
        #expect(viewModel.isReady)
        #expect(viewModel.tasks.isEmpty)

        viewModel.persistenceFailure = nil
        await viewModel.load()

        #expect(viewModel.persistenceFailure == .load)
    }

    @Test("After a failed load every edit is refused, so saved data cannot be overwritten")
    func editsRefusedAfterFailedLoad() async {
        let store = UnreadableTaskStore()
        let viewModel = makeViewModel(store: store)

        // Edits are refused before the first load, too.
        #expect(!viewModel.canEdit)
        #expect(!viewModel.add(Fixture.draft("Too early")))

        await viewModel.load()

        #expect(viewModel.loadState == .failed)
        #expect(!viewModel.canEdit)
        #expect(!viewModel.add(Fixture.draft("Would overwrite")))
        await viewModel.waitForPendingSave()

        #expect(viewModel.tasks.isEmpty)
        #expect(viewModel.persistenceFailure == .load)
        let saveCount = await store.saveCount
        #expect(saveCount == 0)
    }

    @Test("An unreadable file that was set aside starts an empty, editable list")
    func corruptedFileStartsEmpty() async {
        let viewModel = makeViewModel(store: FailingTaskStore(reportsCorruptionOnLoad: true))

        await viewModel.load()

        #expect(viewModel.loadState == .loaded)
        #expect(viewModel.canEdit)
        #expect(viewModel.tasks.isEmpty)
        #expect(viewModel.persistenceFailure == .corrupted)
        #expect(viewModel.add(Fixture.draft("First task after recovery")))
    }

    // MARK: - Editing

    @Test("Adding a task shows it and saves it")
    func add() async {
        let store = InMemoryTaskStore()
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        let added = viewModel.add(Fixture.draft("  Pay rent  ", priority: .high))
        await viewModel.waitForPendingSave()

        #expect(added)
        #expect(viewModel.tasks.count == 1)
        #expect(viewModel.tasks.first?.title == "Pay rent")
        #expect(viewModel.tasks.first?.priority == .high)
        #expect(viewModel.tasks.first?.createdAt == Fixture.now)
        let saved = await store.load()
        #expect(saved == viewModel.tasks)
    }

    @Test("A draft without a title is rejected and nothing is saved")
    func addInvalid() async {
        let store = InMemoryTaskStore()
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        let added = viewModel.add(Fixture.draft("   "))
        await viewModel.waitForPendingSave()

        #expect(!added)
        #expect(viewModel.tasks.isEmpty)
        let saveCount = await store.saveCount
        #expect(saveCount == 0)
    }

    @Test("Updating changes the edited fields and saves")
    func update() async throws {
        let original = Fixture.task("Old title", priority: .low)
        let store = InMemoryTaskStore(tasks: [original])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        var draft = viewModel.makeDraft(editing: original)
        draft.title = "New title"
        draft.priority = .high
        draft.hasDueDate = true
        draft.dueDate = Fixture.day(2).addingTimeInterval(3600)
        let updated = viewModel.update(original.id, with: draft)
        await viewModel.waitForPendingSave()

        #expect(updated)
        let task = try #require(viewModel.tasks.first)
        #expect(viewModel.tasks.count == 1)
        #expect(task.id == original.id)
        #expect(task.title == "New title")
        #expect(task.priority == .high)
        #expect(task.dueDate == Fixture.day(2))
        let saved = await store.load()
        #expect(saved == viewModel.tasks)
    }

    @Test("Updating a task that no longer exists changes nothing")
    func updateMissing() async {
        let store = InMemoryTaskStore(tasks: [Fixture.task("Keep me")])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()
        let before = viewModel.tasks

        let updated = viewModel.update(UUID(), with: Fixture.draft("Ghost"))
        await viewModel.waitForPendingSave()

        #expect(!updated)
        #expect(viewModel.tasks == before)
        let saveCount = await store.saveCount
        #expect(saveCount == 0)
    }

    @Test("Toggling completes a task, and toggling again reopens it")
    func toggleCompletion() async throws {
        let original = Fixture.task("Water plants")
        let viewModel = makeViewModel(store: InMemoryTaskStore(tasks: [original]))
        await viewModel.load()

        viewModel.toggleCompletion(of: original.id)
        let completed = try #require(viewModel.tasks.first)
        #expect(completed.isCompleted)
        #expect(completed.completedAt == Fixture.now)

        viewModel.toggleCompletion(of: original.id)
        let reopened = try #require(viewModel.tasks.first)
        #expect(!reopened.isCompleted)
    }

    @Test("Deleting removes only the chosen task")
    func delete() async {
        let keep = Fixture.task("Keep")
        let remove = Fixture.task("Remove")
        let store = InMemoryTaskStore(tasks: [keep, remove])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.delete(remove.id)
        await viewModel.waitForPendingSave()

        #expect(viewModel.tasks == [keep])
        let saved = await store.load()
        #expect(saved == [keep])
    }

    @Test("Clearing completed tasks keeps the unfinished ones")
    func clearCompleted() async {
        let active = Fixture.task("Active")
        let done = Fixture.task("Done", completedAt: Fixture.now)
        let store = InMemoryTaskStore(tasks: [active, done])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.clearCompleted()
        await viewModel.waitForPendingSave()

        #expect(viewModel.tasks == [active])
        let saved = await store.load()
        #expect(saved == [active])
    }

    @Test("Clearing completed tasks does not save when there are none")
    func clearCompletedWithoutCompletedTasks() async {
        let store = InMemoryTaskStore(tasks: [Fixture.task("Active")])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.clearCompleted()
        await viewModel.waitForPendingSave()

        let saveCount = await store.saveCount
        #expect(saveCount == 0)
    }

    @Test("Deleting everything empties the list and the store")
    func deleteAll() async {
        let store = InMemoryTaskStore(tasks: [Fixture.task("One"), Fixture.task("Two")])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.deleteAll()
        await viewModel.waitForPendingSave()

        #expect(viewModel.tasks.isEmpty)
        let saved = await store.load()
        #expect(saved.isEmpty)
    }

    // MARK: - Filtering and statistics

    @Test("The visible list follows the filter and the search text")
    func visibleTasks() async {
        let tasks = [
            Fixture.task("Buy milk"),
            Fixture.task("Buy stamps", completedAt: Fixture.now),
            Fixture.task("Call Sara"),
        ]
        let viewModel = makeViewModel(store: InMemoryTaskStore(tasks: tasks))
        await viewModel.load()

        #expect(viewModel.visibleTasks.count == 3)

        viewModel.filter = .active
        #expect(Set(viewModel.visibleTasks.map(\.title)) == ["Buy milk", "Call Sara"])

        viewModel.filter = .completed
        #expect(viewModel.visibleTasks.map(\.title) == ["Buy stamps"])

        viewModel.filter = .all
        viewModel.searchText = "  buy "
        #expect(Set(viewModel.visibleTasks.map(\.title)) == ["Buy milk", "Buy stamps"])

        viewModel.searchText = "nothing matches this"
        #expect(viewModel.visibleTasks.isEmpty)
    }

    @Test("Statistics follow the task list")
    func statistics() async {
        let tasks = [
            Fixture.task("Overdue", dueInDays: -1),
            Fixture.task("Done", completedAt: Fixture.now),
        ]
        let viewModel = makeViewModel(store: InMemoryTaskStore(tasks: tasks))
        await viewModel.load()

        #expect(viewModel.statistics.total == 2)
        #expect(viewModel.statistics.completed == 1)
        #expect(viewModel.statistics.overdue == 1)
        #expect(viewModel.statistics.completionRate == 0.5)
        #expect(viewModel.isOverdue(tasks[0]))
        #expect(!viewModel.isOverdue(tasks[1]))
    }

    @Test("Overdue is judged again only when the reference date is refreshed")
    func referenceDateRefresh() async {
        let clock = MutableClock(Fixture.now)
        let dueToday = Fixture.task("Due today", dueInDays: 0)
        let viewModel = TaskListViewModel(
            store: InMemoryTaskStore(tasks: [dueToday]),
            calendar: Fixture.calendar,
            now: { clock.date }
        )
        await viewModel.load()

        #expect(viewModel.statistics.dueToday == 1)
        #expect(viewModel.statistics.overdue == 0)
        #expect(!viewModel.isOverdue(dueToday))

        // The next day arrives, but nothing has asked the view model to look.
        clock.date = Fixture.day(1).addingTimeInterval(3600)
        #expect(viewModel.statistics.overdue == 0)
        #expect(!viewModel.isOverdue(dueToday))

        viewModel.refreshReferenceDate()

        #expect(viewModel.statistics.dueToday == 0)
        #expect(viewModel.statistics.overdue == 1)
        #expect(viewModel.isOverdue(dueToday))
    }

    // MARK: - Saving

    @Test("A failed save is reported and the edit stays on screen")
    func saveFailure() async {
        let viewModel = makeViewModel(store: FailingTaskStore(failsOnSave: true))
        await viewModel.load()

        viewModel.add(Fixture.draft("Will not reach disk"))
        await viewModel.waitForPendingSave()

        #expect(viewModel.persistenceFailure == .save)
        #expect(viewModel.tasks.count == 1)
    }

    @Test("Rapid edits are saved in order, ending with the final list")
    func savesInOrder() async {
        let store = InMemoryTaskStore()
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        for index in 1...20 {
            viewModel.add(Fixture.draft("Task \(index)"))
        }
        let firstID = viewModel.tasks[0].id
        viewModel.toggleCompletion(of: firstID)
        viewModel.delete(viewModel.tasks[1].id)
        await viewModel.waitForPendingSave()

        #expect(viewModel.tasks.count == 19)
        let saved = await store.load()
        #expect(saved == viewModel.tasks)
        let saveCount = await store.saveCount
        #expect(saveCount == 22)
    }
}
