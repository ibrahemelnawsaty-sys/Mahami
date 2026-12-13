import MahamiCore
import SwiftUI

/// A small colored capsule naming a task's priority.
struct PriorityBadge: View {
    let priority: TaskPriority

    var body: some View {
        Label {
            Text(loc: priority.titleKey)
        } icon: {
            Image(systemName: priority.symbolName)
        }
        .labelStyle(.titleAndIcon)
        .font(.caption.weight(.medium))
        .foregroundStyle(priority.tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(priority.tint.opacity(0.14), in: Capsule())
    }
}

/// A task's due day, shown in red once the task is overdue.
struct DueDateLabel: View {
    let date: Date
    let isOverdue: Bool

    var body: some View {
        Label {
            Text(date, format: .dateTime.day().month(.abbreviated))
        } icon: {
            Image(systemName: isOverdue ? "exclamationmark.circle.fill" : "calendar")
        }
        .labelStyle(.titleAndIcon)
        .font(.caption)
        .foregroundStyle(isOverdue ? Color.red : Color.secondary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(loc: isOverdue ? "task.overdue.accessibility" : "task.due.accessibility"))
        .accessibilityValue(Text(date, format: .dateTime.day().month(.wide).year()))
    }
}
