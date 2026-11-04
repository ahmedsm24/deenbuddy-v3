import DeenBuddyKit
import SwiftUI

/// Settings → Personalization → My Name (section 3.2).
struct MyNameView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var choice: NameChoice
    @State private var customName: String

    init(current: NamePreference) {
        _choice = State(initialValue: current.choice)
        _customName = State(initialValue: current.customName ?? "")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DBSpacing.lg) {
                Text("Choose how Deen Buddy greets you. Your choice stays on this iPhone.")
                    .font(.subheadline)
                    .foregroundStyle(DBColor.textSecondary)

                NameChoiceList(choice: $choice, customName: $customName)

                GreetingPreview(text: Greeting.salaam(to: candidate?.displayName ?? model.displayName))

                Button("Save", action: save)
                    .buttonStyle(.dbPrimary)
                    .disabled(!canSave)
                    .accessibilityIdentifier("myName.save")
            }
            .padding(DBSpacing.xl)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle("My Name")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var candidate: NamePreference? {
        try? NamePreference.resolve(choice: choice, customInput: customName).get()
    }

    private var canSave: Bool {
        guard let candidate else { return false }
        return candidate != model.namePreference
    }

    private func save() {
        guard let candidate else { return }
        model.updateNamePreference(candidate)
        dismiss()
    }
}
