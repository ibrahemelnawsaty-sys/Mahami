import MahamiCore
import SwiftUI

/// Appearance, language, data management and app information.
struct SettingsView: View {
    let viewModel: TaskListViewModel

    @AppStorage(SettingsKey.appearance) private var appearance: AppAppearance = .system
    @AppStorage(SettingsKey.language) private var language: AppLanguage = .system
    @State private var isConfirmingDeleteAll = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(selection: $appearance) {
                        ForEach(AppAppearance.allCases) { option in
                            Text(loc: option.titleKey).tag(option)
                        }
                    } label: {
                        Label {
                            Text(loc: "settings.appearance")
                        } icon: {
                            Image(systemName: "circle.lefthalf.filled")
                        }
                    }

                    Picker(selection: $language) {
                        ForEach(AppLanguage.allCases) { option in
                            option.title.tag(option)
                        }
                    } label: {
                        Label {
                            Text(loc: "settings.language")
                        } icon: {
                            Image(systemName: "globe")
                        }
                    }
                } header: {
                    Text(loc: "settings.section.display")
                } footer: {
                    Text(loc: "settings.language.footer")
                }

                Section {
                    Button(role: .destructive) {
                        isConfirmingDeleteAll = true
                    } label: {
                        Label {
                            Text(loc: "settings.deleteAll")
                        } icon: {
                            Image(systemName: "trash")
                        }
                    }
                    .disabled(viewModel.tasks.isEmpty)
                } header: {
                    Text(loc: "settings.section.data")
                }

                Section {
                    LabeledContent {
                        Text(verbatim: appVersion)
                    } label: {
                        Text(loc: "settings.version")
                    }
                } header: {
                    Text(loc: "settings.section.about")
                }
            }
            .navigationTitle(Text(loc: "settings.title"))
            .confirmationDialog(
                Text(loc: "settings.deleteAll.title"),
                isPresented: $isConfirmingDeleteAll,
                titleVisibility: .visible
            ) {
                Button(role: .destructive) {
                    viewModel.deleteAll()
                } label: {
                    Text(loc: "settings.deleteAll")
                }
            } message: {
                Text(loc: "settings.deleteAll.message")
            }
        }
    }

    /// The marketing version and build number from the app's Info.plist.
    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String ?? "—"
        return "\(version) (\(build))"
    }
}
