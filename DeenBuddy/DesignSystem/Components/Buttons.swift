import SwiftUI

/// Plum capsule with ivory text (10:1 contrast). Disabled, it becomes a faint
/// plum tint with plum text rather than a greyed-out plum.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(isEnabled ? DBColor.textOnAccent : DBColor.plum.opacity(0.5))
            .padding(.horizontal, DBSpacing.xl)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(
                isEnabled ? DBColor.plum.opacity(configuration.isPressed ? 0.82 : 1) : DBColor.plum.opacity(0.08),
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

/// Circular icon button used over artwork: 44 points, growing with the icon at
/// larger text sizes.
struct CircleIconButtonStyle: ButtonStyle {
    @ScaledMetric(relativeTo: .body) private var diameter: CGFloat = 44

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(DBColor.plum)
            .frame(width: max(diameter, 44), height: max(diameter, 44))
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
