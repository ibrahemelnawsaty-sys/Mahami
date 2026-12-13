import MahamiCore
import SwiftUI

// How the platform-independent model types appear on screen.

extension TaskPriority {
    var titleKey: LocalizedStringKey {
        switch self {
        case .low:
            return "priority.low"
        case .medium:
            return "priority.medium"
        case .high:
            return "priority.high"
        }
    }

    var symbolName: String {
        switch self {
        case .low:
            return "arrow.down"
        case .medium:
            return "minus"
        case .high:
            return "arrow.up"
        }
    }

    var tint: Color {
        switch self {
        case .low:
            return .blue
        case .medium:
            return .orange
        case .high:
            return .red
        }
    }
}

extension TaskFilter {
    var titleKey: LocalizedStringKey {
        switch self {
        case .all:
            return "filter.all"
        case .active:
            return "filter.active"
        case .completed:
            return "filter.completed"
        }
    }
}

extension TaskListViewModel.PersistenceFailure {
    var messageKey: LocalizedStringKey {
        switch self {
        case .load:
            return "error.load.message"
        case .corrupted:
            return "error.corrupted.message"
        case .save:
            return "error.save.message"
        }
    }
}
