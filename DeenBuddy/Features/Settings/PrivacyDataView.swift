// DeenBuddy/Features/Settings/PrivacyDataView.swift
import DeenBuddyKit
import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct PrivacyDataView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var inventory: DataInventory?
    @State private var document: PrivateExportDocument?
    @State private var exporting = false
    @State private var confirmExport = false
    @State private var confirmErase = false
    @State private var issue: String?

    var body: some View {
        List {
            if let issue {
                Section {
                    Text(issue)
                    Button("Refresh inventory", action: refresh)
                }
            }
            Section("Data on this iPhone") {
                if let inventory {
                    if inventory.isEmpty { Text("No saved data yet.") }
                    ForEach(inventory.files, id: \.relativePath) { item in
                        VStack(alignment: .leading, spacing: DBSpacing.xs) {
                            Text(item.record?.categories.map(\.title).joined(separator: ", ") ?? (item.isImportedQuranAudio ? "Imported Quran audio" : "Unrecognized file"))
                            Text(item.relativePath).font(.footnote).textSelection(.enabled)
                            Text(item.domain == .private ? "Private" : "Shared-space file on this iPhone")
                                .font(.caption)
                                .foregroundStyle(DBColor.textSecondary)
                        }
                    }
                } else {
                    Text("Data inventory unavailable.")
                }
            }
            Section {
                Button("Export my data") { confirmExport = true }
                    .disabled(inventory == nil || exporting)
                Button("Erase app data", role: .destructive) { confirmErase = true }
                    .disabled(exporting)
            } header: {
                Text("Manage your data")
            } footer: {
                Text("Erasing retains the one-time gift marker and returns to Home. It does not remove backups or copies you exported. Disconnect in Together first to also revoke server access.")
            }
            Section("Permissions and sharing") {
                Button("Open iPhone settings") {
                    if let settings = URL(string: UIApplication.openSettingsURLString) {
                        openURL(settings)
                    }
                }
                Text("Personal entries, Quran reading and listening progress, AI memories, and prayer excusal reasons are outside Together’s sharing boundary.")
                Text("Together sign-in credentials and the device key stay in Keychain and are excluded from export. Erasing app data removes them.")
                Text("Companion chats and memories are excluded from device backups. Other app data may be backed up. iCloud Backup uses end-to-end encryption when Advanced Data Protection is enabled.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle("Privacy & Data")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: refresh)
        .alert("Export a readable copy?", isPresented: $confirmExport) {
            Button("Cancel", role: .cancel) {}
            Button("Continue", action: makeExport)
        } message: {
            Text("The export includes private entries, companion chats, memories, and preferences. Imported recitations are listed without the audio files. Choose a destination you trust.")
        }
        .confirmationDialog("Erase data on this iPhone?", isPresented: $confirmErase) {
            Button("Erase app data", role: .destructive) {
                if (try? model.togetherStore.load(TogetherSyncState.self))?.pair != nil {
                    issue = "Disconnect your Together pair before erasing this iPhone’s data."
                    return
                }
                do {
                    try TogetherKeychain.removeAll()
                } catch {
                    issue = "Couldn’t clear Together credentials. Unlock your iPhone and try again."
                    return
                }
                ReminderSettingsView.clearScheduledReminder()
                PrayerAlerts.clear()
                if !model.eraseAllData() {
                    refresh()
                    issue = "Erasing did not finish. Some items may remain. Review the inventory and try again."
                }
            }
        } message: {
            Text("This removes saved activity, entries, and settings from this app. Your one-time gift marker stays.")
        }
        .fileExporter(
            isPresented: $exporting,
            document: document,
            contentType: .json,
            defaultFilename: "DeenBuddy-Private-Export"
        ) { result in
            document = nil
            if case .failure = result { issue = "Export did not finish. Try again." }
        }
    }

    private func refresh() {
        do {
            inventory = try model.dataInventory()
            issue = nil
        } catch {
            inventory = nil
            issue = "The complete inventory couldn’t be read. Unlock your iPhone and try again."
        }
    }

    private func makeExport() {
        do {
            document = PrivateExportDocument(data: try model.exportData())
            exporting = true
        } catch {
            issue = "No export was created because some data couldn’t be read."
        }
    }
}

private struct PrivateExportDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    let data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
