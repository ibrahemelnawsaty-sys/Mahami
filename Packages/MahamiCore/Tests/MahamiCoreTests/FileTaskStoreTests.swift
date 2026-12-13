import Foundation
import MahamiCore
import Testing

@Suite("FileTaskStore")
struct FileTaskStoreTests {
    /// A fresh directory per test, removed when the test's `defer` runs.
    private func makeTemporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("MahamiCoreTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    @Test("Loading before anything was saved returns no tasks")
    func loadsEmptyWhenFileIsMissing() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = FileTaskStore(fileURL: directory.appendingPathComponent("tasks.json"))

        let tasks = try await store.load()

        #expect(tasks.isEmpty)
    }

    @Test("Saved tasks come back unchanged from a new store on the same file")
    func roundTrip() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let fileURL = directory.appendingPathComponent("tasks.json")
        let tasks = [
            Fixture.task("مراجعة التقرير", notes: "قبل الاجتماع", priority: .high, dueInDays: 1),
            Fixture.task("Buy groceries", priority: .low, completedAt: Fixture.now),
            Fixture.task("Precise time", createdAt: Fixture.now.addingTimeInterval(0.125)),
        ]

        try await FileTaskStore(fileURL: fileURL).save(tasks)
        let reloaded = try await FileTaskStore(fileURL: fileURL).load()

        #expect(reloaded == tasks)
    }

    @Test("Saving creates missing parent directories")
    func createsParentDirectories() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let fileURL = directory
            .appendingPathComponent("nested", isDirectory: true)
            .appendingPathComponent("deeper", isDirectory: true)
            .appendingPathComponent("tasks.json")
        let store = FileTaskStore(fileURL: fileURL)

        try await store.save([Fixture.task("Only task")])

        #expect(FileManager.default.fileExists(atPath: fileURL.path))
    }

    @Test("Saving replaces what was stored before")
    func saveReplaces() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = FileTaskStore(fileURL: directory.appendingPathComponent("tasks.json"))
        let replacement = [Fixture.task("Second")]

        try await store.save([Fixture.task("First"), Fixture.task("Also first")])
        try await store.save(replacement)
        let reloaded = try await store.load()

        #expect(reloaded == replacement)
    }

    @Test("An unreadable file is reported, set aside, and no longer blocks the store")
    func corruptedFileIsQuarantined() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let fileURL = directory.appendingPathComponent("tasks.json")
        let garbage = Data("this is not json".utf8)
        try garbage.write(to: fileURL)
        let store = FileTaskStore(fileURL: fileURL)

        await #expect(throws: TaskStoreError.corruptedData) {
            _ = try await store.load()
        }

        #expect(!FileManager.default.fileExists(atPath: fileURL.path))
        let quarantined = try Data(contentsOf: store.quarantineURL)
        #expect(quarantined == garbage)

        let afterQuarantine = try await store.load()
        #expect(afterQuarantine.isEmpty)
    }

    @Test("Valid JSON with the wrong shape counts as corrupted")
    func wrongShapeIsCorrupted() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let fileURL = directory.appendingPathComponent("tasks.json")
        try Data(#"{"unexpected": true}"#.utf8).write(to: fileURL)
        let store = FileTaskStore(fileURL: fileURL)

        await #expect(throws: TaskStoreError.corruptedData) {
            _ = try await store.load()
        }
    }
}
