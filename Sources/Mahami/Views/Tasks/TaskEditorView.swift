import MahamiCore
import SwiftUI

/// The sheet for creating a task or editing an existing one.
struct TaskEditorView: View {
    let isNew: Bool
    let onSave: (TaskDraft) -> Void

    /// What the form started with, kept in state so a redraw of the screen
    /// behind the sheet cannot replace it and make an untouched form look edited.
    @State private var initialDraft: TaskDraft
    @State private var draft: TaskDraft
    @FocusState private var isTitleFocused: Bool
    @Environment(\.dismiss) private var dismiss

    init(draft: TaskDraft, isNew: Bool, onSave: @escaping (TaskDraft) -> Void) {
        self.isNew = isNew
        self.onSave = onSave
        _initialDraft = State(initialValue: draft)
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(text: $draft.title, axis: .vertical) {
                        Text(loc: "editor.title.placeholder")
                    }
                    .focused($isTitleFocused)

                    TextField(text: $draft.notes, axis: .vertical) {
                        Text(loc: "editor.notes.placeholder")
                    }
                    .lineLimit(3...6)
                }

                Section {
                    Picker(selection: $draft.priority) {
                        ForEach(TaskPriority.allCases.reversed(), id: \.self) { priority in
                            Text(loc: priority.titleKey).tag(priority)
                        }
                    } label: {
                        Text(loc: "editor.priority")
                    }

                    Toggle(isOn: $draft.hasDueDate.animation()) {
                        Text(loc: "editor.dueDate.toggle")
                    }

                    if draft.hasDueDate {
                        DatePicker(selection: $draft.dueDate, displayedComponents: .date) {
                            Text(loc: "editor.dueDate")
                        }
                    }
                }
            }
            .navigationTitle(Text(loc: isNew ? "editor.new.title" : "editor.edit.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text(loc: "action.cancel")
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        onSave(draft)
                        dismiss()
                    } label: {
                        Text(loc: "action.save")
                    }
                    .disabled(!draft.isValid)
                }
            }
            .interactiveDismissDisabled(draft != initialDraft)
            .onAppear {
                isTitleFocused = isNew
            }
        }
    }
}
