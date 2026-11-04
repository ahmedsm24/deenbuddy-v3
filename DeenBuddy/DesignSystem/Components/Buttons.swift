import SwiftUI

/// Plum capsule with ivory text (10:1 contrast).
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(DBColor.textOnAccent)
            .padding(.horizontal, DBSpacing.xl)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(
                DBColor.plum.opacity(isEnabled ? (configuration.isPressed ? 0.82 : 1) : 0.4),
                in: Capsule()
            )
            .contentShape(Capsule())
    }
}

/// Plum text on a blush capsule.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(DBColor.textAccent)
            .padding(.horizontal, DBSpacing.lg)
            .padding(.vertical, 10)
            .frame(minHeight: 44)
            .background(DBColor.blush.opacity(configuration.isPressed ? 0.7 : 1), in: Capsule())
            .contentShape(Capsule())
    }
}

/// 44-point circular icon button used over artwork.
struct CircleIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(DBColor.plum)
            .frame(width: 44, height: 44)
            .background(DBColor.ivory.opacity(configuration.isPressed ? 0.7 : 0.9), in: Circle())
            .overlay(Circle().strokeBorder(DBColor.hairline, lineWidth: 1))
            .contentShape(Circle())
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var dbPrimary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var dbSecondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}

extension ButtonStyle where Self == CircleIconButtonStyle {
    static var dbCircleIcon: CircleIconButtonStyle { CircleIconButtonStyle() }
}
