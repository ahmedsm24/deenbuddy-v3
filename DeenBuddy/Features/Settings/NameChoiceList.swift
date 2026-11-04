import DeenBuddyKit
import SwiftUI

/// Full name, suggested short name, or a custom name (section 3.2).
/// Used by the birthday presentation and by Settings → Personalization → My Name.
struct NameChoiceList: View {
    @Binding var choice: NameChoice
    @Binding var customName: String
    @FocusState private var isCustomFieldFocused: Bool

    var body: some View {
        VStack(spacing: DBSpacing.sm) {
            option(.shortName, title: NamePreference.suggestedShortName, detail: "Suggested")
            option(.fullName, title: NamePreference.fullName, detail: "Full name")
            option(.custom, title: "Something else", detail: "Type the name you'd like")

            if choice == .custom {
                TextField("Your name", text: $customName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($isCustomFieldFocused)
                    .font(.body)
                    .foregroundStyle(DBColor.textPrimary)
                    .padding(DBSpacing.lg)
                    .background(DBColor.card, in: RoundedRectangle(cornerRadius: DBRadius.chip, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: DBRadius.chip, style: .continuous)
                            .strokeBorder(DBColor.plum.opacity(0.35), lineWidth: 1)
                    )
                    .accessibilityIdentifier("name.custom.field")

                if let validationMessage {
                    Text(validationMessage)
                        .font(.footnote)
                        .foregroundStyle(DBColor.textAccent)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("name.custom.validation")
                }
            }
        }
    }

    /// Shown only after something was typed, so choosing "Something else" does
    /// not greet the user with an error.
    private var validationMessage: String? {
        guard choice == .custom, !customName.isEmpty else { return nil }
        switch NamePreference.resolve(choice: .custom, customInput: customName) {
        case .success:
            return nil
        case .failure(.empty):
            return "Please enter a name."
        case let .failure(.tooLong(maximum)):
            return "Please keep it to \(maximum) characters or fewer."
        }
    }

    private func option(_ value: NameChoice, title: String, detail: String) -> some View {
        let isSelected = choice == value
        return Button {
            choice = value
            isCustomFieldFocused = value == .custom
        } label: {
            HStack(spacing: DBSpacing.md) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(DBColor.textPrimary)
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(DBColor.textSecondary)
                }
                Spacer(minLength: DBSpacing.sm)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? DBColor.plum : DBColor.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(DBSpacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                isSelected ? DBColor.lavender : DBColor.card,
                in: RoundedRectangle(cornerRadius: DBRadius.chip, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DBRadius.chip, style: .continuous)
                    .strokeBorder(isSelected ? DBColor.plum.opacity(0.35) : DBColor.hairline, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: DBRadius.chip, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("name.option.\(value.rawValue)")
    }
}

struct GreetingPreview: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: DBSpacing.xs) {
            Text("Preview")
                .eyebrowStyle()
            Text(text)
                .font(DBFont.heading(.title3))
                .foregroundStyle(DBColor.textAccent)
                .accessibilityIdentifier("name.preview")
        }
        .dbCard(background: DBColor.blush.opacity(0.5))
        .accessibilityElement(children: .combine)
    }
}
