import DeenBuddyKit
import SwiftUI

/// Settings, presented as a sheet from Home.
struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            SettingsView()
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                            .accessibilityIdentifier("settings.done")
                    }
                }
        }
        .tint(DBColor.plum)
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            if let error = model.lastStorageError {
                Section {
                    StorageIssueBanner(error: error, onRetry: model.canRetryStorage ? { model.retryStorage() } : nil) { model.clearStorageError() }
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }

            Section("Personalization") {
                NavigationLink {
                    PersonalStudioView()
                } label: {
                    Label("Personal Studio", systemImage: "paintpalette.fill")
                }
                .accessibilityIdentifier("settings.studio")

                NavigationLink {
                    MyNameView(current: model.namePreference)
                } label: {
                    LabeledContent {
                        Text(model.displayName)
                            .foregroundStyle(DBColor.textSecondary)
                    } label: {
                        Label("My Name", systemImage: "person.crop.circle")
                    }
                }
                .accessibilityIdentifier("settings.myName")
            }

            Section {
                NavigationLink {
                    PrivacyDataView()
                } label: {
                    Label("Privacy & Data", systemImage: "lock.shield")
                }
                .accessibilityIdentifier("settings.privacyData")
                Label {
                    Text("Personal tools work without an account or internet. Together only shares what you and your partner explicitly enable.")
                        .font(.subheadline)
                        .foregroundStyle(DBColor.textPrimary)
                } icon: {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(DBColor.plum)
                }
            } header: {
                Text("Privacy")
            } footer: {
                Text("Like other apps, Deen Buddy's data is included in your iPhone backups if you use them.")
                    .foregroundStyle(DBColor.textSecondary)
            }
        }
        .scrollContentBackground(.hidden)
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}
