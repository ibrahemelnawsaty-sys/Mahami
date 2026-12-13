import MahamiCore
import SwiftUI

/// What the editor sheet is working on.
private enum EditorTarget: Identifiable {
    case new
    case existing(TaskItem)

    var id: String {
        switch self {
        case .new:
            return "new"
        case .existing(let task):
            return task.id.uuidString
        }
    }
}

/// The main screen: a progress summary, a filter, and the task list.
struct TaskListView: View {
    @Bindable var viewModel: TaskListViewModel

    @State private var editorTarget: EditorTarget? = nil
    @State private var isConfirmingClear = false
    /// Counts tasks the user completed here, to play a haptic for each one.
    @State private var completionCount = 0

    var body: some View {
        let tasks = viewModel.visibleTasks
        NavigationStack {
            List {
                Section {
                    SummaryCard(statistics: viewModel.statistics)
                    filterPicker
                }

                Section {
                    if !viewModel.isReady {
                        loadingRow
                    } else if viewModel.loadState == .failed {
                        loadFailedState
                    } else if tasks.isEmpty {
                        emptyState
                    } else {
                        ForEach(tasks) { task in
                            row(for: task)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .animation(.default, value: tasks)
            .navigationTitle(Text(loc: "tasks.title"))
            .searchable(text: $viewModel.searchText, prompt: Text(loc: "tasks.search.prompt"))
            .toolbar {
                toolbarContent
            }
            .sheet(item: $editorTarget) { target in
                editor(for: target)
            }
            .confirmationDialog(
                Text(loc: "tasks.clearCompleted.title"),
                isPresented: $isConfirmingClear,
                titleVisibility: .visible
            ) {
                Button(role: .destructive) {
                    viewModel.clearCompleted()
                } label: {
                    Text(loc: "action.clearCompleted")
                }
            } message: {
                Text(loc: "tasks.clearCompleted.message")
            }
            .sensoryFeedback(.success, trigger: completionCount)
        }
    }

    // MARK: - Rows

    private var filterPicker: some View {
        Picker(selection: $viewModel.filter) {
            ForEach(TaskFilter.allCases, id: \.self) { filter in
                Text(loc: filter.titleKey).tag(filter)
            }
        } label: {
            Text(loc: "filter.label")
        }
        .pickerStyle(.segmented)
    }

    private var loadingRow: some View {
        ProgressView()
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
            .listRowBackground(Color.clear)
    }

    private func row(for task: TaskItem) -> some View {
        TaskRowView(
            task: task,
            isOverdue: viewModel.isOverdue(task),
            onToggle: { toggleCompletion(of: task) },
            onEdit: { editorTarget = .existing(task) }
        )
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                toggleCompletion(of: task)
            } label: {
                Label {
                    Text(loc: task.isCompleted ? "action.markActive" : "action.markDone")
                } icon: {
                    Image(systemName: task.isCompleted ? "arrow.uturn.backward" : "checkmark")
                }
            }
            .tint(task.isCompleted ? Color.gray : Color.green)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                viewModel.delete(task.id)
            } label: {
                Label {
                    Text(loc: "action.delete")
                } icon: {
                    Image(systemName: "trash")
                }
            }
        }
    }

    private var loadFailedState: some View {
        ContentUnavailableView {
            Label {
                Text(loc: "tasks.loadFailed.title")
            } icon: {
                Image(systemName: "exclamationmark.triangle")
            }
        } description: {
            Text(loc: "tasks.loadFailed.message")
        } actions: {
            Button {
                Task { await viewModel.load() }
            } label: {
                Text(loc: "action.retry")
            }
            .buttonStyle(.borderedProminent)
        }
        .listRowBackground(Color.clear)
    }

    @ViewBuilder
    private var emptyState: some View {
        if viewModel.tasks.isEmpty {
            ContentUnavailableView {
                Label {
                    Text(loc: "tasks.empty.title")
                } icon: {
                    Image(systemName: "checklist")
                }
            } description: {
                Text(loc: "tasks.empty.message")
            } actions: {
                Button {
                    editorTarget = .new
                } label: {
                    Text(loc: "action.addTask")
                }
                .buttonStyle(.borderedProminent)
            }
            .listRowBackground(Color.clear)
        } else {
            ContentUnavailableView {
                Label {
                    Text(loc: "tasks.noMatch.title")
                } icon: {
                    Image(systemName: "magnifyingglass")
                }
            } description: {
                Text(loc: "tasks.noMatch.message")
            }
            .listRowBackground(Color.clear)
        }
    }

    // MARK: - Toolbar and sheets

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Menu {
                Button(role: .destructive) {
                    isConfirmingClear = true
                } label: {
                    Label {
                        Text(loc: "action.clearCompleted")
                    } icon: {
                        Image(systemName: "trash")
                    }
                }
                .disabled(viewModel.statistics.completed == 0)
            } label: {
                Label {
                    Text(loc: "action.more")
                } icon: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }

        ToolbarItem(placement: .topBarTrailing) {
            Button {
                editorTarget = .new
            } label: {
                Label {
                    Text(loc: "action.addTask")
                } icon: {
                    Image(systemName: "plus")
                }
            }
            .disabled(!viewModel.canEdit)
        }
    }

    @ViewBuilder
    private func editor(for target: EditorTarget) -> some View {
        switch target {
        case .new:
            TaskEditorView(draft: viewModel.makeDraft(), isNew: true) { draft in
                viewModel.add(draft)
            }
        case .existing(let task):
            TaskEditorView(draft: viewModel.makeDraft(editing: task), isNew: false) { draft in
                viewModel.update(task.id, with: draft)
            }
        }
    }

    // MARK: - Actions

    private func toggleCompletion(of task: TaskItem) {
        if !task.isCompleted {
            completionCount += 1
        }
        viewModel.toggleCompletion(of: task.id)
    }
}

/// The card at the top of the list: a progress ring and a one-line status.
private struct SummaryCard: View {
    let statistics: TaskStatistics

    var body: some View {
        HStack(spacing: 16) {
            ProgressRing(progress: statistics.completionRate, lineWidth: 8)
                .frame(width: 64, height: 64)

            VStack(alignment: .leading, spacing: 4) {
                Text(loc: "summary.progress \(statistics.completed) \(statistics.total)")
                    .font(.headline)
                status
                    .font(.subheadline)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var status: some View {
        if statistics.total == 0 {
            Text(loc: "summary.status.empty")
                .foregroundStyle(Color.secondary)
        } else if statistics.overdue > 0 {
            Text(loc: "summary.status.overdue \(statistics.overdue)")
                .foregroundStyle(Color.red)
        } else if statistics.dueToday > 0 {
            Text(loc: "summary.status.dueToday \(statistics.dueToday)")
                .foregroundStyle(Color.orange)
        } else if statistics.active == 0 {
            Text(loc: "summary.status.allDone")
                .foregroundStyle(Color.green)
        } else {
            Text(loc: "summary.status.onTrack")
                .foregroundStyle(Color.secondary)
        }
    }
}
