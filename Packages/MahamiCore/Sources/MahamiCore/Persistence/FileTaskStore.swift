import Foundation

/// Stores tasks as one JSON file, written atomically.
///
/// The file carries a schema version so a later release can migrate old data.
public actor FileTaskStore: TaskStore {
    private struct Envelope: Codable {
        static let currentVersion = 1

        var version: Int
        var tasks: [TaskItem]
    }

    private let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// A store at `Application Support/Mahami/tasks.json` in the app's sandbox.
    public static func makeDefault() -> FileTaskStore {
        let fileManager = FileManager.default
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let fileURL = base
            .appendingPathComponent("Mahami", isDirectory: true)
            .appendingPathComponent("tasks.json", isDirectory: false)
        return FileTaskStore(fileURL: fileURL)
    }

    public func load() throws -> [TaskItem] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        let data = try Data(contentsOf: fileURL)
        do {
            return try JSONDecoder().decode(Envelope.self, from: data).tasks
        } catch is DecodingError {
            // Move the unreadable file aside so the next save cannot overwrite
            // data that might still be recoverable.
            try? quarantineCorruptedFile()
            throw TaskStoreError.corruptedData
        }
    }

    public func save(_ tasks: [TaskItem]) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let envelope = Envelope(version: Envelope.currentVersion, tasks: tasks)
        try encoder.encode(envelope).write(to: fileURL, options: .atomic)
    }

    /// Where an unreadable file is moved to: `tasks.corrupted.json`.
    public nonisolated var quarantineURL: URL {
        fileURL.deletingPathExtension().appendingPathExtension("corrupted.json")
    }

    private func quarantineCorruptedFile() throws {
        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: quarantineURL.path) {
            try fileManager.removeItem(at: quarantineURL)
        }
        try fileManager.moveItem(at: fileURL, to: quarantineURL)
    }
}
