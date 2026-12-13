import Foundation
import MahamiCore
import Testing

@Suite("TaskItem")
struct TaskItemTests {
    @Test("Completing records the time once; reopening clears it")
    func completion() {
        var task = Fixture.task("Write report")
        #expect(!task.isCompleted)

        task.setCompleted(true, at: Fixture.now)
        #expect(task.isCompleted)
        #expect(task.completedAt == Fixture.now)

        task.setCompleted(true, at: Fixture.now.addingTimeInterval(60))
        #expect(task.completedAt == Fixture.now)

        task.setCompleted(false, at: Fixture.now)
        #expect(!task.isCompleted)
        #expect(task.completedAt == nil)
    }

    @Test("A task is overdue only after its due day has passed")
    func overdue() {
        let calendar = Fixture.calendar
        let now = Fixture.now

        #expect(Fixture.task("yesterday", dueInDays: -1).isOverdue(at: now, calendar: calendar))
        #expect(!Fixture.task("today", dueInDays: 0).isOverdue(at: now, calendar: calendar))
        #expect(!Fixture.task("tomorrow", dueInDays: 1).isOverdue(at: now, calendar: calendar))
        #expect(!Fixture.task("no due date").isOverdue(at: now, calendar: calendar))

        let finishedLate = Fixture.task("finished late", dueInDays: -1, completedAt: now)
        #expect(!finishedLate.isOverdue(at: now, calendar: calendar))
    }

    @Test("Due today covers the whole day and ignores finished tasks")
    func dueToday() {
        let calendar = Fixture.calendar
        let now = Fixture.now

        #expect(Fixture.task("today", dueInDays: 0).isDueToday(at: now, calendar: calendar))
        #expect(!Fixture.task("tomorrow", dueInDays: 1).isDueToday(at: now, calendar: calendar))
        #expect(!Fixture.task("no due date").isDueToday(at: now, calendar: calendar))

        let finished = Fixture.task("finished", dueInDays: 0, completedAt: now)
        #expect(!finished.isDueToday(at: now, calendar: calendar))
    }

    @Test("Search ignores case and looks in the title and the notes")
    func searchMatching() {
        let task = Fixture.task("Buy Coffee", notes: "From the corner shop")

        #expect(task.matches(""))
        #expect(task.matches("coffee"))
        #expect(task.matches("COFFEE"))
        #expect(task.matches("corner"))
        #expect(!task.matches("tea"))
    }

    @Test("Search ignores Arabic diacritics")
    func searchIgnoresArabicDiacritics() {
        let task = Fixture.task("شراء قَهْوَة")

        #expect(task.matches("قهوة"))
        #expect(!task.matches("شاي"))
    }

    @Test("Unfinished tasks sort by due date, priority, then newest; finished tasks come last")
    func displayOrder() {
        let dueTomorrow = Fixture.task("due tomorrow", priority: .low, dueInDays: 1)
        let dueNextWeek = Fixture.task("due next week", priority: .high, dueInDays: 7)
        let urgent = Fixture.task("no due date, high", priority: .high)
        let someday = Fixture.task("no due date, low", priority: .low)
        let doneEarlier = Fixture.task(
            "done earlier",
            completedAt: Fixture.now.addingTimeInterval(-3600)
        )
        let doneLater = Fixture.task("done later", completedAt: Fixture.now)

        let sorted = [doneEarlier, someday, dueNextWeek, doneLater, urgent, dueTomorrow]
            .sorted(by: TaskItem.displayOrder)

        #expect(sorted.map(\.title) == [
            "due tomorrow",
            "due next week",
            "no due date, high",
            "no due date, low",
            "done later",
            "done earlier",
        ])
    }

    @Test("Among otherwise equal tasks the newest comes first")
    func newestFirst() {
        let older = Fixture.task("older", createdAt: Fixture.now.addingTimeInterval(-60))
        let newer = Fixture.task("newer", createdAt: Fixture.now)

        let sorted = [older, newer].sorted(by: TaskItem.displayOrder)

        #expect(sorted.map(\.title) == ["newer", "older"])
    }
}

@Suite("TaskFilter")
struct TaskFilterTests {
    @Test("Each filter keeps the right tasks")
    func includes() {
        let active = Fixture.task("active")
        let done = Fixture.task("done", completedAt: Fixture.now)

        #expect(TaskFilter.all.includes(active))
        #expect(TaskFilter.all.includes(done))
        #expect(TaskFilter.active.includes(active))
        #expect(!TaskFilter.active.includes(done))
        #expect(!TaskFilter.completed.includes(active))
        #expect(TaskFilter.completed.includes(done))
    }
}

@Suite("TaskDraft")
struct TaskDraftTests {
    @Test("A draft needs a title that is not blank")
    func validation() {
        var draft = TaskDraft(defaultDueDate: Fixture.now)
        #expect(!draft.isValid)

        draft.title = "   \n"
        #expect(!draft.isValid)

        draft.title = "  Call the bank  "
        #expect(draft.isValid)
        #expect(draft.trimmedTitle == "Call the bank")
    }

    @Test("Making a task trims text and snaps the due date to the start of its day")
    func makeTask() {
        var draft = TaskDraft(defaultDueDate: Fixture.now)
        draft.title = "  Call the bank  "
        draft.notes = "  before noon \n"
        draft.priority = .high
        draft.hasDueDate = true
        draft.dueDate = Fixture.now

        let task = draft.makeTask(now: Fixture.now, calendar: Fixture.calendar)

        #expect(task.title == "Call the bank")
        #expect(task.notes == "before noon")
        #expect(task.priority == .high)
        #expect(task.dueDate == Fixture.day(0))
        #expect(task.createdAt == Fixture.now)
        #expect(!task.isCompleted)
    }

    @Test("Turning the due date off drops it")
    func noDueDate() {
        var draft = Fixture.draft("Call the bank")
        draft.hasDueDate = false
        draft.dueDate = Fixture.day(3)

        let task = draft.makeTask(now: Fixture.now, calendar: Fixture.calendar)

        #expect(task.dueDate == nil)
    }

    @Test("A draft made from a task starts with that task's values")
    func initFromTask() {
        let task = Fixture.task("Renew passport", notes: "Bring photos", priority: .high, dueInDays: 5)

        let draft = TaskDraft(task: task, defaultDueDate: Fixture.now)

        #expect(draft.title == "Renew passport")
        #expect(draft.notes == "Bring photos")
        #expect(draft.priority == .high)
        #expect(draft.hasDueDate)
        #expect(draft.dueDate == Fixture.day(5))
    }

    @Test("Applying a draft keeps the task's identity, creation time and completion")
    func apply() {
        let createdAt = Fixture.now.addingTimeInterval(-86_400)
        var task = Fixture.task("Old title", dueInDays: 2, completedAt: Fixture.now, createdAt: createdAt)
        let originalID = task.id

        var draft = TaskDraft(task: task, defaultDueDate: Fixture.now)
        draft.title = "New title"
        draft.priority = .low
        draft.hasDueDate = false
        draft.apply(to: &task, calendar: Fixture.calendar)

        #expect(task.id == originalID)
        #expect(task.createdAt == createdAt)
        #expect(task.completedAt == Fixture.now)
        #expect(task.title == "New title")
        #expect(task.priority == .low)
        #expect(task.dueDate == nil)
    }
}

@Suite("TaskStatistics")
struct TaskStatisticsTests {
    @Test("An empty list has zero counts and a zero completion rate")
    func empty() {
        let statistics = TaskStatistics(tasks: [], now: Fixture.now, calendar: Fixture.calendar)

        #expect(statistics.total == 0)
        #expect(statistics.active == 0)
        #expect(statistics.completed == 0)
        #expect(statistics.completionRate == 0)
    }

    @Test("Counts cover totals, overdue, due today and priorities of unfinished tasks")
    func counts() {
        let tasks = [
            Fixture.task("overdue", priority: .high, dueInDays: -2),
            Fixture.task("due today", priority: .high, dueInDays: 0),
            Fixture.task("later", priority: .low, dueInDays: 4),
            Fixture.task("done", priority: .high, dueInDays: -2, completedAt: Fixture.now),
        ]

        let statistics = TaskStatistics(tasks: tasks, now: Fixture.now, calendar: Fixture.calendar)

        #expect(statistics.total == 4)
        #expect(statistics.completed == 1)
        #expect(statistics.active == 3)
        #expect(statistics.overdue == 1)
        #expect(statistics.dueToday == 1)
        #expect(statistics.completionRate == 0.25)
        #expect(statistics.activeCount(for: .high) == 2)
        #expect(statistics.activeCount(for: .medium) == 0)
        #expect(statistics.activeCount(for: .low) == 1)
    }
}
