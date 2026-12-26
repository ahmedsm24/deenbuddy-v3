// DeenBuddy/Features/Settings/PersonalStudioView.swift
import DeenBuddyKit
import SwiftUI

struct PersonalStudioView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            if let error = model.lastStorageError {
                StorageIssueBanner(error: error, onRetry: model.canRetryStorage ? { model.retryStorage() } : nil) {
                    model.clearStorageError()
                }
                .listRowBackground(Color.clear)
            }
            Section("Appearance") {
                ForEach(AppTheme.allCases) { theme in
                    Button {
                        model.selectTheme(theme)
                    } label: {
                        choice(theme.title, selected: model.theme == theme)
                    }
                    .accessibilityIdentifier("studio.theme.\(theme.rawValue)")
                }
            }
            Section("Experience") {
                ForEach(Experience.allCases) { experience in
                    Button {
                        model.selectExperience(experience)
                    } label: {
                        choice(experience.title, detail: experience.summary, selected: model.experience == experience)
                    }
                    .accessibilityIdentifier("studio.experience.\(experience.rawValue)")
                }
            }
            Section("Personalization") {
                NavigationLink {
                    MyNameView(current: model.namePreference)
                } label: {
                    LabeledContent("My Name", value: model.displayName)
                }
            }
        }
        .buttonStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle("Personal Studio")
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("studio")
    }

    private func choice(_ title: String, detail: String? = nil, selected: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: DBSpacing.xs) {
                Text(title).foregroundStyle(DBColor.textPrimary)
                if let detail {
                    Text(detail).font(.footnote).foregroundStyle(DBColor.textSecondary)
                }
            }
            Spacer()
            if selected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(DBColor.textAccent)
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
