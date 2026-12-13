import MahamiCore
import SwiftUI

@main
struct MahamiApp: App {
    @State private var viewModel: TaskListViewModel

    init() {
        let store = FileTaskStore.makeDefault()
        _viewModel = State(initialValue: TaskListViewModel(store: store))
    }

    var body: some Scene {
        WindowGroup {
            RootView(viewModel: viewModel)
        }
    }
}
