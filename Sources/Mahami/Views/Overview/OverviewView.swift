import MahamiCore
import SwiftUI

/// A dashboard of where the task list stands: overall progress, key counts,
/// and unfinished tasks by priority.
struct OverviewView: View {
    let viewModel: TaskListViewModel

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        let statistics = viewModel.statistics
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    progressCard(statistics)

                    LazyVGrid(columns: columns, spacing: 12) {
                        StatTile(
                            titleKey: "overview.stat.active",
                            value: statistics.active,
                            symbolName: "circle.dashed",
                            tint: Theme.accent
                        )
                        StatTile(
                            titleKey: "overview.stat.completed",
                            value: statistics.completed,
                            symbolName: "checkmark.circle.fill",
                            tint: .green
                        )
                        StatTile(
                            titleKey: "overview.stat.dueToday",
                            value: statistics.dueToday,
                            symbolName: "calendar",
                            tint: .orange
                        )
                        StatTile(
                            titleKey: "overview.stat.overdue",
                            value: statistics.overdue,
                            symbolName: "exclamationmark.circle.fill",
                            tint: .red
                        )
                    }

                    priorityCard(statistics)
                }
                .padding()
            }
            .background(Theme.screenBackground)
            .navigationTitle(Text(loc: "overview.title"))
        }
    }

    private func progressCard(_ statistics: TaskStatistics) -> some View {
        HStack(spacing: 20) {
            ProgressRing(progress: statistics.completionRate, lineWidth: 12)
                .frame(width: 104, height: 104)

            VStack(alignment: .leading, spacing: 6) {
                Text(loc: "overview.progress.title")
                    .font(.headline)
                Text(loc: "summary.progress \(statistics.completed) \(statistics.total)")
                    .font(.subheadline)
                    .foregroundStyle(Color.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Theme.cardBackground, in: Theme.cardShape)
        .accessibilityElement(children: .combine)
    }

    private func priorityCard(_ statistics: TaskStatistics) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(loc: "overview.priority.title")
                .font(.headline)

            ForEach(TaskPriority.allCases.reversed(), id: \.self) { priority in
                PriorityRow(
                    priority: priority,
                    count: statistics.activeCount(for: priority),
                    total: statistics.active
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.cardBackground, in: Theme.cardShape)
    }
}

/// One number with a caption and an icon.
private struct StatTile: View {
    let titleKey: LocalizedStringKey
    let value: Int
    let symbolName: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: symbolName)
                .font(.title3)
                .foregroundStyle(tint)

            Text(value, format: .number)
                .font(.system(.title, design: .rounded).weight(.bold))
                .contentTransition(.numericText())

            Text(loc: titleKey)
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.cardBackground, in: Theme.cardShape)
        .accessibilityElement(children: .combine)
    }
}

/// How many unfinished tasks have a given priority, as a count and a bar.
private struct PriorityRow: View {
    let priority: TaskPriority
    let count: Int
    /// All unfinished tasks; the bar shows `count` as a share of this.
    let total: Int

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Label {
                    Text(loc: priority.titleKey)
                } icon: {
                    Image(systemName: priority.symbolName)
                        .foregroundStyle(priority.tint)
                }
                .font(.subheadline)

                Spacer()

                Text(count, format: .number)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.secondary)
            }

            ProgressView(value: Double(count), total: Double(max(total, 1)))
                .tint(priority.tint)
        }
        .accessibilityElement(children: .combine)
    }
}
