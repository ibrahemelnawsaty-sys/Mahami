import MahamiCore
import SwiftUI

/// One task in the list: a completion button, then the details, which open
/// the editor when tapped.
struct TaskRowView: View {
    let task: TaskItem
    let isOverdue: Bool
    let onToggle: () -> Void
    let onEdit: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(task.isCompleted ? Color.green : task.priority.tint)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(loc: task.isCompleted ? "action.markActive" : "action.markDone"))

            Button(action: onEdit) {
                details
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text(loc: "task.edit.hint"))
        }
        .padding(.vertical, 4)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: task.title)
                .font(.body)
                .strikethrough(task.isCompleted)
                .foregroundStyle(task.isCompleted ? Color.secondary : Color.primary)
                .multilineTextAlignment(.leading)

            if !task.notes.isEmpty {
                Text(verbatim: task.notes)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }

            HStack(spacing: 8) {
                PriorityBadge(priority: task.priority)
                if let dueDate = task.dueDate {
                    DueDateLabel(date: dueDate, isOverdue: isOverdue)
                }
            }
        }
    }
}
