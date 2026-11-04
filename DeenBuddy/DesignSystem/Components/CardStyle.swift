import SwiftUI

struct DBCardModifier: ViewModifier {
    var background: Color
    var padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background, in: RoundedRectangle(cornerRadius: DBRadius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DBRadius.card, style: .continuous)
                    .strokeBorder(DBColor.hairline, lineWidth: 1)
            )
            .shadow(color: DBColor.plum.opacity(0.06), radius: 12, x: 0, y: 6)
    }
}

extension View {
    func dbCard(background: Color = DBColor.card, padding: CGFloat = DBSpacing.lg) -> some View {
        modifier(DBCardModifier(background: background, padding: padding))
    }
}

/// An Islamic-arch frame: a semicircular top over straight sides.
struct ArchShape: Shape {
    func path(in rect: CGRect) -> Path {
        let topRadius = min(rect.width / 2, rect.height)
        return UnevenRoundedRectangle(
            topLeadingRadius: topRadius,
            bottomLeadingRadius: DBRadius.card,
            bottomTrailingRadius: DBRadius.card,
            topTrailingRadius: topRadius,
            style: .circular
        )
        .path(in: rect)
    }
}
