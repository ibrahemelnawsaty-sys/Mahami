import MahamiCore
import SwiftUI

/// The tab bar and everything that applies app-wide: loading, appearance,
/// language and the storage error alert.
struct RootView: View {
    let viewModel: TaskListViewModel

    @AppStorage(SettingsKey.appearance) private var appearance: AppAppearance = .system
    @AppStorage(SettingsKey.language) private var language: AppLanguage = .system
    @AppStorage(SettingsKey.selectedTab) private var selectedTab: AppTab = .tasks

    var body: some View {
        TabView(selection: $selectedTab) {
            TaskListView(viewModel: viewModel)
                .tabItem {
                    Label {
                        Text(loc: "tab.tasks")
                    } icon: {
                        Image(systemName: "checklist")
                    }
                }
                .tag(AppTab.tasks)

            OverviewView(viewModel: viewModel)
                .tabItem {
                    Label {
                        Text(loc: "tab.overview")
                    } icon: {
                        Image(systemName: "chart.pie")
                    }
                }
                .tag(AppTab.overview)

            SettingsView(viewModel: viewModel)
                .tabItem {
                    Label {
                        Text(loc: "tab.settings")
                    } icon: {
                        Image(systemName: "gearshape")
                    }
                }
                .tag(AppTab.settings)
        }
        .tint(Theme.accent)
        .task {
            await viewModel.load()
        }
        .alert(
            Text(loc: "error.title"),
            isPresented: isShowingFailure,
            presenting: viewModel.persistenceFailure
        ) { _ in
            Button(role: .cancel) {
            } label: {
                Text(loc: "action.ok")
            }
        } message: { failure in
            Text(loc: failure.messageKey)
        }
        .modifier(LanguageOverride(language: language))
        .preferredColorScheme(appearance.colorScheme)
    }

    private var isShowingFailure: Binding<Bool> {
        Binding(
            get: { viewModel.persistenceFailure != nil },
            set: { isShowing in
                if !isShowing {
                    viewModel.persistenceFailure = nil
                }
            }
        )
    }
}
